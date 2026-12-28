import Foundation
#if canImport(ParasocialCore)
import ParasocialCore
#endif
#if canImport(UIKit)
import UIKit
#endif

@MainActor
final class AppState: ObservableObject {
    enum Tab: String, CaseIterable {
        case feed = "Feed"
        case persona = "Persona"
        case system = "System"
    }

    enum AIProviderPreset: String, CaseIterable, Identifiable {
        case apple = "Apple"
        case openai = "OpenAI"
        case claude = "Claude"
        case gemini = "Gemini"

        var id: String { rawValue }
        var label: String { rawValue }

        var baseURL: String {
            switch self {
            case .apple: return ""
            case .openai: return "https://api.openai.com/v1"
            case .claude: return "https://api.anthropic.com/v1"
            case .gemini: return "https://generativelanguage.googleapis.com/v1beta/openai"
            }
        }

        var defaultModel: String {
            switch self {
            case .apple: return "Apple Intelligence (On-Device)"
            case .openai: return "gpt-4o-mini"
            case .claude: return "claude-3-5-haiku-latest"
            case .gemini: return "gemini-2.5-flash"
            }
        }
    }

    private static let appearanceKey = "parasocial.appearance"
    private static let providerKey = "parasocial.provider"
    private static let slidersKey = "parasocial.sliders"
    private static let apiKeyAccount = "parasocial.byo_api_key"

    private let onboardingStore = OnboardingStore()

    @Published var selectedTab: Tab = .feed
    @Published var selectedProvider: AIProviderPreset {
        didSet {
            UserDefaults.standard.set(selectedProvider.rawValue, forKey: Self.providerKey)
        }
    }
    @Published var appearance: AppearanceMode {
        didSet {
            UserDefaults.standard.set(appearance.rawValue, forKey: Self.appearanceKey)
        }
    }
    @Published var apiKeyInput: String = ""
    @Published var apiKeyMasked: String = ""

    @Published var messages: [FeedMessage] = []
    @Published var localFacts: [LocalFact] = []
    @Published var sliders: PersonalitySliders = PersonalitySliders()
    @Published var previewScenario: String = "User said: 'That 3pm review felt weirdly intense today.'"
    @Published var previewReply: String = ""
    @Published var lastError: String?
    @Published var isBusy: Bool = false

    @Published var quietHoursStart: Int = 22
    @Published var quietHoursEnd: Int = 8
    @Published var dailyNudgeBudget: Int = 4
    @Published var onboardingCompleted: Bool = false
    @Published var onboardingProfile: OnboardingProfile = OnboardingProfile()

    let speechService = OnDeviceSpeechService()
    let memoryStore = try? LocalMemoryStore()
    let proactivityEngine = LocalProactivityEngine()

    init() {
        let savedAppearance = UserDefaults.standard.string(forKey: Self.appearanceKey) ?? AppearanceMode.system.rawValue
        self.appearance = AppearanceMode(rawValue: savedAppearance) ?? .system
        let savedProvider = UserDefaults.standard.string(forKey: Self.providerKey) ?? AIProviderPreset.apple.rawValue
        self.selectedProvider = AIProviderPreset(rawValue: savedProvider) ?? .apple
        if let savedKey = KeychainHelper.load(account: Self.apiKeyAccount), !savedKey.isEmpty {
            self.apiKeyMasked = "•••• \(savedKey.suffix(4))"
        }
        if let memoryStore {
            self.messages = memoryStore.loadMessages(limit: 50)
            self.localFacts = memoryStore.listFacts(limit: 25)
        }
        if let savedSlidersData = UserDefaults.standard.data(forKey: Self.slidersKey),
           let decodedSliders = try? JSONDecoder().decode(PersonalitySliders.self, from: savedSlidersData) {
            self.sliders = decodedSliders
        }
        self.onboardingCompleted = onboardingStore.hasCompletedOnboarding
        self.onboardingProfile = onboardingStore.loadProfile()
        self.quietHoursStart = proactivityEngine.quietHoursStart
        self.quietHoursEnd = proactivityEngine.quietHoursEnd
        self.dailyNudgeBudget = proactivityEngine.effectiveDailyBudget(for: sliders.proactivity)
        Task {
            await speechService.refreshAssetStatus()
        }
    }

    var unreadCount: Int {
        messages.filter(\.unread).count
    }

    var orbState: OrbState {
        if isBusy { return .thinking }
        if speechService.isListening { return .listening }
        return .idle
    }

    func markFeedRead() {
        messages = messages.map {
            FeedMessage(
                id: $0.id,
                createdAt: $0.createdAt,
                role: $0.role,
                content: $0.content,
                tier: $0.tier,
                triggerReason: $0.triggerReason,
                unread: false
            )
        }
    }

    func submitInput(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isBusy = true
        lastError = nil
        defer { isBusy = false }

        let now = ISO8601DateFormatter().string(from: Date())
        let userMsg = FeedMessage(
            id: UUID().uuidString,
            createdAt: now,
            role: "user",
            content: trimmed,
            tier: 0,
            triggerReason: "direct",
            unread: false
        )
        messages.insert(userMsg, at: 0)
        memoryStore?.saveMessage(userMsg, synced: true)
        _ = memoryStore?.extractAndStoreFacts(from: trimmed)
        if let facts = memoryStore?.listFacts(limit: 25) {
            localFacts = facts
        }
        _ = await proactivityEngine.scheduleIfAllowed(for: trimmed, sliders: sliders)

        do {
            let savedKey = selectedProvider == .apple
                ? ""
                : (KeychainHelper.load(account: Self.apiKeyAccount) ?? "")
            let reply = try await LocalIntelligence.generateDirectReply(
                prompt: trimmed,
                sliders: sliders,
                baseURL: selectedProvider.baseURL,
                apiKey: savedKey,
                model: selectedProvider.defaultModel,
                profileSummary: memoryStore?.livingProfileSummary() ?? ""
            )
            let assistantMsg = FeedMessage(
                id: UUID().uuidString,
                createdAt: ISO8601DateFormatter().string(from: Date()),
                role: "assistant",
                content: reply,
                tier: savedKey.isEmpty ? 0 : 2,
                triggerReason: "direct",
                unread: true
            )
            messages.insert(assistantMsg, at: 0)
            memoryStore?.saveMessage(assistantMsg, synced: true)
            triggerHaptic(.light)
        } catch {
            lastError = error.localizedDescription
        }
    }

    func savePersona() {
        if let data = try? JSONEncoder().encode(sliders) {
            UserDefaults.standard.set(data, forKey: Self.slidersKey)
        }
    }

    func applyPreset(_ name: String) {
        guard let preset = PersonalitySliders.presets[name] else { return }
        sliders = preset
        savePersona()
        triggerHaptic(.light)
    }

    func testVoice() async {
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        do {
            let savedKey = selectedProvider == .apple
                ? ""
                : (KeychainHelper.load(account: Self.apiKeyAccount) ?? "")
            previewReply = try await LocalIntelligence.generateDirectReply(
                prompt: previewScenario,
                sliders: sliders,
                baseURL: selectedProvider.baseURL,
                apiKey: savedKey,
                model: selectedProvider.defaultModel,
                profileSummary: memoryStore?.livingProfileSummary() ?? ""
            )
        } catch {
            lastError = error.localizedDescription
        }
    }

    func saveAPIKey() {
        lastError = nil
        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        KeychainHelper.save(trimmed, account: Self.apiKeyAccount)
        apiKeyMasked = "•••• \(trimmed.suffix(4))"
        apiKeyInput = ""
        triggerHaptic(.light)
    }

    func saveOnboardingAPIKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        KeychainHelper.save(trimmed, account: Self.apiKeyAccount)
        apiKeyMasked = "•••• \(trimmed.suffix(4))"
    }

    func clearProviderKey() {
        lastError = nil
        KeychainHelper.delete(account: Self.apiKeyAccount)
        apiKeyMasked = ""
        apiKeyInput = ""
        triggerHaptic(.light)
    }

    func deleteLocalFact(id: String) {
        memoryStore?.deleteFact(id: id)
        localFacts = memoryStore?.listFacts(limit: 25) ?? []
        triggerHaptic(.light)
    }

    func saveProactivitySettings() {
        lastError = nil
        proactivityEngine.quietHoursStart = quietHoursStart
        proactivityEngine.quietHoursEnd = quietHoursEnd
        proactivityEngine.dailyBudgetOverride = dailyNudgeBudget
        triggerHaptic(.light)
    }

    func completeOnboarding(with profile: OnboardingProfile) async {
        let calibrated = OnboardingCalibrator.calibrate(
            voice: profile.voiceVibe,
            boundaries: profile.boundariesVibe,
            warmth: profile.warmthVibe,
            name: profile.preferredName
        )
        sliders = calibrated.sliders
        savePersona()
        dailyNudgeBudget = calibrated.dailyNudgeBudget
        proactivityEngine.dailyBudgetOverride = calibrated.dailyNudgeBudget

        let cleanName = profile.preferredName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanFocus = profile.currentFocus.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanName.isEmpty {
            memoryStore?.addFact(
                LocalFact(
                    fact: "User prefers to be called \(cleanName).",
                    entity: "name",
                    category: "personal",
                    importance: 3
                )
            )
        }
        if !cleanFocus.isEmpty {
            memoryStore?.addFact(
                LocalFact(
                    fact: "Current focus: \(cleanFocus)",
                    entity: "focus",
                    category: "personal",
                    importance: 2
                )
            )
            _ = await proactivityEngine.scheduleIfAllowed(for: cleanFocus, sliders: sliders)
        }
        if let facts = memoryStore?.listFacts(limit: 25) {
            localFacts = facts
        }

        let savedKey = selectedProvider == .apple
            ? ""
            : (KeychainHelper.load(account: Self.apiKeyAccount) ?? "")
        let canCallIntelligence = LocalIntelligence.appleIntelligenceAvailable
            || (selectedProvider != .apple && !savedKey.isEmpty)

        var greetingText = OnboardingCalibrator.fallbackGreeting(
            name: cleanName,
            focus: cleanFocus,
            sliders: sliders
        )
        if canCallIntelligence {
            let prompt = "Introduce yourself in 1-2 short sentences to \(cleanName.isEmpty ? "the user" : cleanName)."
                + (cleanFocus.isEmpty ? "" : " They mentioned: \"\(cleanFocus)\".")
            if let generated = try? await LocalIntelligence.generateDirectReply(
                prompt: prompt,
                sliders: sliders,
                baseURL: selectedProvider.baseURL,
                apiKey: savedKey,
                model: selectedProvider.defaultModel,
                profileSummary: memoryStore?.livingProfileSummary() ?? ""
            ), !generated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                greetingText = generated
            }
        }

        let welcomeMsg = FeedMessage(
            id: UUID().uuidString,
            createdAt: ISO8601DateFormatter().string(from: Date()),
            role: "assistant",
            content: greetingText,
            tier: canCallIntelligence ? 2 : 0,
            triggerReason: "onboarding",
            unread: true
        )
        messages.insert(welcomeMsg, at: 0)
        memoryStore?.saveMessage(welcomeMsg, synced: true)

        onboardingStore.markCompleted(profile)
        onboardingProfile = onboardingStore.loadProfile()
        selectedTab = .feed
        onboardingCompleted = true
        triggerHaptic(.medium)
    }

    func replayOnboarding() {
        onboardingStore.resetOnboarding()
        onboardingCompleted = false
        triggerHaptic(.light)
    }

    private enum HapticStyle {
        case light, medium, heavy
    }

    private func triggerHaptic(_ style: HapticStyle) {
        #if canImport(UIKit)
        let feedbackStyle: UIImpactFeedbackGenerator.FeedbackStyle = switch style {
        case .heavy: .heavy
        case .medium: .medium
        case .light: .light
        }
        UIImpactFeedbackGenerator(style: feedbackStyle).impactOccurred()
        #endif
    }
}
