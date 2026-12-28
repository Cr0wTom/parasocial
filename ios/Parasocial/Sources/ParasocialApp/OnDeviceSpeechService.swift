import AVFoundation
import Foundation
import Speech

@MainActor
final class OnDeviceSpeechService: ObservableObject {
    enum AssetState: Equatable {
        case unknown
        case unsupported
        case needsDownload
        case downloading(Double)
        case installed
    }

    @Published var assetState: AssetState = .unknown
    @Published var isListening: Bool = false
    @Published var volatileText: String = ""
    @Published var finalizedText: String = ""
    @Published var errorMessage: String?

    private let audioEngine = AVAudioEngine()
    private var inputContinuation: AsyncStream<Any>.Continuation?
    private var analyzerTask: Task<Void, Never>?
    private var resultTask: Task<Void, Never>?
    private var legacyRequest: SFSpeechAudioBufferRecognitionRequest?
    private var legacyTask: SFSpeechRecognitionTask?
    private var activeStopHandler: (() async -> Void)?

    var combinedTranscript: String {
        [finalizedText, volatileText]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    func refreshAssetStatus() async {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            await checkSpeechAnalyzerAssetStatus()
            return
        }
        #endif
        let recognizer = SFSpeechRecognizer(locale: .current)
        assetState = (recognizer?.supportsOnDeviceRecognition ?? false) ? .installed : .unsupported
    }

    func installSpeechAssets() async {
        errorMessage = nil
        #if os(iOS)
        if #available(iOS 26.0, *) {
            await downloadSpeechAnalyzerAssets()
            return
        }
        #endif
        let status = await requestSpeechAuthorization()
        if status != .authorized {
            errorMessage = "Speech recognition permission not granted."
            return
        }
        await refreshAssetStatus()
    }

    func toggleListening() async {
        if isListening {
            await stopListening()
        } else {
            await startListening()
        }
    }

    func startListening() async {
        errorMessage = nil
        let authStatus = await requestSpeechAuthorization()
        guard authStatus == .authorized else {
            errorMessage = "Speech recognition permission denied."
            return
        }

        volatileText = ""
        finalizedText = ""

        #if os(iOS)
        if #available(iOS 26.0, *) {
            await startSpeechAnalyzerSession()
            return
        }
        #endif
        await startLegacyOnDeviceRecognizer()
    }

    func stopListening() async {
        if let stopHandler = activeStopHandler {
            await stopHandler()
            activeStopHandler = nil
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        isListening = false
    }

    private func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    #if os(iOS)
    @available(iOS 26.0, *)
    private func makeTranscriber() -> SpeechTranscriber {
        SpeechTranscriber(locale: Locale.current, preset: .progressiveTranscription)
    }

    @available(iOS 26.0, *)
    private func checkSpeechAnalyzerAssetStatus() async {
        let transcriber = makeTranscriber()
        let status = await AssetInventory.status(forModules: [transcriber])
        switch status {
        case .installed:
            assetState = .installed
        case .downloading:
            assetState = .downloading(0.5)
        case .supported:
            assetState = .needsDownload
        case .unsupported:
            assetState = .unsupported
        @unknown default:
            assetState = .unknown
        }
    }

    @available(iOS 26.0, *)
    private func downloadSpeechAnalyzerAssets() async {
        let transcriber = makeTranscriber()
        do {
            let status = await AssetInventory.status(forModules: [transcriber])
            if status == .installed {
                assetState = .installed
                return
            }
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
                assetState = .downloading(0.05)
                let progressTask = Task { @MainActor in
                    while !Task.isCancelled && !request.progress.isFinished {
                        self.assetState = .downloading(request.progress.fractionCompleted)
                        try? await Task.sleep(for: .milliseconds(200))
                    }
                }
                defer { progressTask.cancel() }
                try await request.downloadAndInstall()
            }
            await checkSpeechAnalyzerAssetStatus()
        } catch {
            errorMessage = error.localizedDescription
            await checkSpeechAnalyzerAssetStatus()
        }
    }

    @available(iOS 26.0, *)
    private func startSpeechAnalyzerSession() async {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.allowBluetooth])
            try session.setActive(true)

            let transcriber = makeTranscriber()
            if await AssetInventory.status(forModules: [transcriber]) != .installed {
                await downloadSpeechAnalyzerAssets()
            }

            let analyzer = SpeechAnalyzer(modules: [transcriber])
            guard let targetFormat = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
                errorMessage = "No compatible on-device audio format available."
                return
            }

            let (stream, continuation) = AsyncStream<AnalyzerInput>.makeStream()
            let inputNode = audioEngine.inputNode
            let inputFormat = inputNode.outputFormat(forBus: 0)
            guard let converter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
                errorMessage = "Unable to create AVAudioConverter for SpeechAnalyzer."
                return
            }

            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { buffer, _ in
                let ratio = targetFormat.sampleRate / inputFormat.sampleRate
                let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 1
                guard let converted = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: capacity) else {
                    return
                }
                var convError: NSError?
                converter.convert(to: converted, error: &convError) { _, outStatus in
                    outStatus.pointee = .haveData
                    return buffer
                }
                if convError == nil {
                    continuation.yield(AnalyzerInput(buffer: converted))
                }
            }

            resultTask = Task { @MainActor in
                do {
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        if result.isFinal {
                            if !text.isEmpty {
                                finalizedText = [finalizedText, text]
                                    .filter { !$0.isEmpty }
                                    .joined(separator: " ")
                            }
                            volatileText = ""
                        } else {
                            volatileText = text
                        }
                    }
                } catch {
                    errorMessage = error.localizedDescription
                }
            }

            analyzerTask = Task {
                do {
                    try await analyzer.start(inputSequence: stream)
                } catch {
                    await MainActor.run {
                        self.errorMessage = error.localizedDescription
                    }
                }
            }

            activeStopHandler = { [weak self] in
                continuation.finish()
                try? await analyzer.finalizeAndFinishThroughEndOfInput()
                self?.resultTask?.cancel()
                self?.analyzerTask?.cancel()
            }

            audioEngine.prepare()
            try audioEngine.start()
            isListening = true
        } catch {
            errorMessage = error.localizedDescription
            await stopListening()
        }
    }
    #endif

    private func startLegacyOnDeviceRecognizer() async {
        guard let recognizer = SFSpeechRecognizer(locale: .current), recognizer.isAvailable else {
            errorMessage = "On-device SFSpeechRecognizer is unavailable."
            return
        }
        do {
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.allowBluetooth])
            try session.setActive(true)
            #endif

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
            request.shouldReportPartialResults = true
            legacyRequest = request

            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
                request.append(buffer)
            }

            legacyTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let result {
                        let text = result.bestTranscription.formattedString
                        if result.isFinal {
                            self.finalizedText = text
                            self.volatileText = ""
                        } else {
                            self.volatileText = text
                        }
                    }
                    if let error {
                        self.errorMessage = error.localizedDescription
                    }
                }
            }

            activeStopHandler = { [weak self] in
                self?.legacyRequest?.endAudio()
                self?.legacyTask?.finish()
                self?.legacyRequest = nil
                self?.legacyTask = nil
            }

            audioEngine.prepare()
            try audioEngine.start()
            isListening = true
        } catch {
            errorMessage = error.localizedDescription
            await stopListening()
        }
    }
}
