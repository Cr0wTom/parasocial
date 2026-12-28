import SwiftUI

struct SystemView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var state: AppState

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("System")
                    .font(AmbientTheme.title(24))
                    .foregroundColor(AmbientTheme.ink(scheme))
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(AmbientTheme.accent)
                        .frame(width: 7, height: 7)
                    Text("Zero Backend")
                        .font(AmbientTheme.body(13, weight: .medium))
                        .foregroundColor(AmbientTheme.ink(scheme))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .floatingGlass(cornerRadius: 999)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Appearance
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Appearance")
                            .font(AmbientTheme.body(13, weight: .medium))
                            .foregroundColor(AmbientTheme.muted(scheme))
                        HStack(spacing: 8) {
                            ForEach(AppearanceMode.allCases) { mode in
                                let active = state.appearance == mode
                                Button {
                                    state.appearance = mode
                                } label: {
                                    Text(mode.rawValue)
                                        .font(AmbientTheme.body(13.5, weight: .medium))
                                        .foregroundColor(AmbientTheme.ink(scheme))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(
                                            Capsule()
                                                .fill(active ? AmbientTheme.accent.opacity(0.18) : Color.clear)
                                        )
                                        .flatSurface(
                                            cornerRadius: 999,
                                            border: active ? AmbientTheme.accent.opacity(0.55) : nil
                                        )
                                }
                            }
                        }
                    }
                    .padding(16)
                    .flatSurface(cornerRadius: 22)

                    // On-Device Speech
                    OnDeviceSpeechCard(speechService: state.speechService)

                    // AI Provider (Apple Intelligence default + BYO Keychain keys)
                    VStack(alignment: .leading, spacing: 11) {
                        Text("AI Provider")
                            .font(AmbientTheme.body(13, weight: .medium))
                            .foregroundColor(AmbientTheme.muted(scheme))

                        HStack(spacing: 8) {
                            ForEach(AppState.AIProviderPreset.allCases) { preset in
                                let active = state.selectedProvider == preset
                                Button {
                                    state.selectedProvider = preset
                                } label: {
                                    Text(preset.label)
                                        .font(AmbientTheme.body(13.5, weight: .medium))
                                        .foregroundColor(AmbientTheme.ink(scheme))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(
                                            Capsule()
                                                .fill(active ? AmbientTheme.accent.opacity(0.18) : Color.clear)
                                        )
                                        .flatSurface(
                                            cornerRadius: 999,
                                            border: active ? AmbientTheme.accent.opacity(0.55) : nil
                                        )
                                }
                            }
                        }

                        if state.selectedProvider == .apple {
                            Divider().opacity(0.2)
                            HStack {
                                Text("Status")
                                    .font(AmbientTheme.body(14))
                                    .foregroundColor(AmbientTheme.muted(scheme))
                                Spacer()
                                Text(LocalIntelligence.availabilityStatus.label)
                                    .font(AmbientTheme.body(13))
                                    .foregroundColor(
                                        LocalIntelligence.appleIntelligenceAvailable
                                            ? AmbientTheme.ink(scheme)
                                            : AmbientTheme.accent
                                    )
                            }
                        } else {
                            Divider().opacity(0.2)
                            HStack {
                                Text(state.apiKeyMasked.isEmpty ? "API Key" : "API Key (\(state.apiKeyMasked))")
                                    .font(AmbientTheme.body(14))
                                    .foregroundColor(AmbientTheme.muted(scheme))
                                Spacer()
                                SecureField("Paste key", text: $state.apiKeyInput)
                                    .font(AmbientTheme.body(14))
                                    .foregroundColor(AmbientTheme.ink(scheme))
                                    .multilineTextAlignment(.trailing)
                            }
                        }

                        Divider().opacity(0.2)

                        HStack {
                            Text("Model")
                                .font(AmbientTheme.body(14))
                                .foregroundColor(AmbientTheme.muted(scheme))
                            Spacer()
                            Text(state.selectedProvider.defaultModel)
                                .font(AmbientTheme.body(14))
                                .foregroundColor(AmbientTheme.muted(scheme))
                        }

                        if state.selectedProvider != .apple {
                            HStack(spacing: 8) {
                                Button {
                                    state.saveAPIKey()
                                } label: {
                                    Text("Save key")
                                        .font(AmbientTheme.body(14.5, weight: .medium))
                                        .foregroundColor(AmbientTheme.ink(scheme))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .flatSurface(cornerRadius: 16, elevated: true)
                                }
                                .glassActionButton(prominent: false)

                                if !state.apiKeyMasked.isEmpty {
                                    Button {
                                        state.clearProviderKey()
                                    } label: {
                                        Text("Clear key")
                                            .font(AmbientTheme.body(14.5, weight: .medium))
                                            .foregroundColor(AmbientTheme.accent)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 12)
                                            .flatSurface(cornerRadius: 16, border: AmbientTheme.accent.opacity(0.4))
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                    .flatSurface(cornerRadius: 22)

                    // Living Memory (swipe left or tap trash to forget)
                    VStack(alignment: .leading, spacing: 11) {
                        Text("Living Memory")
                            .font(AmbientTheme.body(13, weight: .medium))
                            .foregroundColor(AmbientTheme.muted(scheme))

                        let summary = state.memoryStore?.livingProfileSummary() ?? ""
                        if summary.isEmpty {
                            Text("No remembered facts yet. Mention preferences or plans in Feed.")
                                .font(AmbientTheme.body(13))
                                .foregroundColor(AmbientTheme.muted(scheme))
                        } else {
                            Text(summary)
                                .font(AmbientTheme.body(13.5))
                                .foregroundColor(AmbientTheme.ink(scheme))
                                .lineSpacing(3)
                        }

                        ForEach(state.localFacts) { fact in
                            Divider().opacity(0.18)
                            MemoryFactRow(
                                text: fact.fact,
                                tag: fact.category
                            ) {
                                state.deleteLocalFact(id: fact.id)
                            }
                        }
                    }
                    .padding(16)
                    .flatSurface(cornerRadius: 22)

                    // Proactivity: Quiet Hours & Daily Nudge Cap
                    VStack(alignment: .leading, spacing: 11) {
                        Text("Proactivity")
                            .font(AmbientTheme.body(13, weight: .medium))
                            .foregroundColor(AmbientTheme.muted(scheme))

                        Stepper(value: $state.quietHoursStart, in: 0...23) {
                            HStack {
                                Text("Quiet Start")
                                    .font(AmbientTheme.body(14.5))
                                    .foregroundColor(AmbientTheme.ink(scheme))
                                Spacer()
                                Text(String(format: "%02d:00", state.quietHoursStart))
                                    .font(AmbientTheme.telemetryMono(14, weight: .medium))
                                    .foregroundColor(AmbientTheme.muted(scheme))
                            }
                        }
                        .tint(AmbientTheme.accent)

                        Divider().opacity(0.18)

                        Stepper(value: $state.quietHoursEnd, in: 0...23) {
                            HStack {
                                Text("Quiet End")
                                    .font(AmbientTheme.body(14.5))
                                    .foregroundColor(AmbientTheme.ink(scheme))
                                Spacer()
                                Text(String(format: "%02d:00", state.quietHoursEnd))
                                    .font(AmbientTheme.telemetryMono(14, weight: .medium))
                                    .foregroundColor(AmbientTheme.muted(scheme))
                            }
                        }
                        .tint(AmbientTheme.accent)

                        Divider().opacity(0.18)

                        Stepper(value: $state.dailyNudgeBudget, in: 0...24) {
                            HStack {
                                Text("Daily Nudge Cap")
                                    .font(AmbientTheme.body(14.5))
                                    .foregroundColor(AmbientTheme.ink(scheme))
                                Spacer()
                                Text("\(state.dailyNudgeBudget)/day")
                                    .font(AmbientTheme.telemetryMono(14, weight: .medium))
                                    .foregroundColor(AmbientTheme.muted(scheme))
                            }
                        }
                        .tint(AmbientTheme.accent)

                        Button {
                            state.saveProactivitySettings()
                        } label: {
                            Text("Save quiet hours & budget")
                                .font(AmbientTheme.body(14.5, weight: .medium))
                                .foregroundColor(AmbientTheme.ink(scheme))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .flatSurface(cornerRadius: 16, elevated: true)
                        }
                        .glassActionButton(prominent: false)
                    }
                    .padding(16)
                    .flatSurface(cornerRadius: 22)

                    // Replay onboarding without clearing keys or memory
                    Button {
                        state.replayOnboarding()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Replay intro setup")
                                    .font(AmbientTheme.body(14.5, weight: .medium))
                                    .foregroundColor(AmbientTheme.ink(scheme))
                                Text("Re-run calibration without wiping keys or memories")
                                    .font(AmbientTheme.body(12.5))
                                    .foregroundColor(AmbientTheme.muted(scheme))
                            }
                            Spacer()
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AmbientTheme.muted(scheme))
                        }
                        .padding(16)
                        .flatSurface(cornerRadius: 20)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 110)
            }
        }
    }
}

private struct OnDeviceSpeechCard: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var speechService: OnDeviceSpeechService

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("On-Device Speech")
                .font(AmbientTheme.body(13, weight: .medium))
                .foregroundColor(AmbientTheme.muted(scheme))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Speech")
                        .font(AmbientTheme.body(15))
                        .foregroundColor(AmbientTheme.ink(scheme))
                    Text(statusSubtitle)
                        .font(AmbientTheme.body(12.5))
                        .foregroundColor(AmbientTheme.muted(scheme))
                }
                Spacer()
                if case .needsDownload = speechService.assetState {
                    Button {
                        Task { await speechService.installSpeechAssets() }
                    } label: {
                        Text("Download")
                            .font(AmbientTheme.body(13.5, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(AmbientTheme.accent))
                    }
                    .glassActionButton(prominent: true)
                } else if case .installed = speechService.assetState {
                    Text("Ready")
                        .font(AmbientTheme.body(13, weight: .medium))
                        .foregroundColor(AmbientTheme.muted(scheme))
                }
            }

            if case let .downloading(progress) = speechService.assetState {
                ProgressView(value: progress)
                    .tint(AmbientTheme.accent)
            }

            if let err = speechService.errorMessage {
                Text(err)
                    .font(AmbientTheme.body(12.5))
                    .foregroundColor(AmbientTheme.accent)
            }

            Text("100% offline transcription with full Hex keyboard compatibility.")
                .font(AmbientTheme.body(12))
                .foregroundColor(AmbientTheme.muted(scheme))
        }
        .padding(16)
        .flatSurface(cornerRadius: 22)
        .task {
            await speechService.refreshAssetStatus()
        }
    }

    private var statusSubtitle: String {
        switch speechService.assetState {
        case .installed: return "Offline language assets installed"
        case .needsDownload: return "Offline assets available to download"
        case let .downloading(p): return "Downloading assets… \(Int(p * 100))%"
        case .unsupported: return "Using fallback on-device recognizer"
        case .unknown: return "Checking speech assets…"
        }
    }
}

private struct MemoryFactRow: View {
    @Environment(\.colorScheme) private var scheme
    let text: String
    let tag: String
    let onForget: () -> Void
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(text)
                    .font(AmbientTheme.body(13.5))
                    .foregroundColor(AmbientTheme.ink(scheme))
                if !tag.isEmpty {
                    Text(tag.capitalized)
                        .font(AmbientTheme.body(11.5, weight: .medium))
                        .foregroundColor(AmbientTheme.muted(scheme))
                }
            }
            Spacer()
            Button(role: .destructive, action: onForget) {
                Image(systemName: "trash")
                    .font(.system(size: 13))
                    .foregroundColor(AmbientTheme.muted(scheme))
                    .padding(6)
            }
            .accessibilityLabel("Forget fact")
        }
        .offset(x: dragOffset)
        .gesture(
            DragGesture(minimumDistance: 20)
                .onChanged { value in
                    if value.translation.width < 0 {
                        dragOffset = max(-72, value.translation.width)
                    }
                }
                .onEnded { value in
                    if value.translation.width < -52 {
                        onForget()
                    }
                    withAnimation(.spring(response: 0.25)) {
                        dragOffset = 0
                    }
                }
        )
    }
}
