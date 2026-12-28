import Foundation

public enum VoiceVibe: String, Codable, CaseIterable, Identifiable, Sendable {
    case deadpan
    case warm
    case analytical

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .deadpan: return "Dry & Concise"
        case .warm: return "Natural & Candid"
        case .analytical: return "Sharp & Thorough"
        }
    }

    public var subtitle: String {
        switch self {
        case .deadpan: return "1-line texts, understated wit, zero filler"
        case .warm: return "Balanced conversational replies with light humor"
        case .analytical: return "Structured, detailed takes with context"
        }
    }
}

public enum BoundariesVibe: String, Codable, CaseIterable, Identifiable, Sendable {
    case quiet
    case balanced
    case proactive

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .quiet: return "Quiet Until Asked"
        case .balanced: return "Notice What Matters"
        case .proactive: return "Frequent Check-Ins"
        }
    }

    public var subtitle: String {
        switch self {
        case .quiet: return "Silent by default; at most 1 follow-up per day"
        case .balanced: return "Speaks up for key reminders and up to 4 nudges/day"
        case .proactive: return "Attentive follow-ups on your day, up to 7 nudges/day"
        }
    }
}

public enum WarmthVibe: String, Codable, CaseIterable, Identifiable, Sendable {
    case honest
    case grounded
    case supportive

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .honest: return "Deadpan & Direct"
        case .grounded: return "Warm & Candid"
        case .supportive: return "Gentle & Protective"
        }
    }

    public var subtitle: String {
        switch self {
        case .honest: return "Pure truth with sharp sarcasm and zero sugarcoating"
        case .grounded: return "Encouraging yet honest when something looks off"
        case .supportive: return "Attentive, steady warmth with soft edge"
        }
    }
}

public struct OnboardingProfile: Codable, Equatable, Sendable {
    public var preferredName: String
    public var currentFocus: String
    public var voiceVibe: VoiceVibe
    public var boundariesVibe: BoundariesVibe
    public var warmthVibe: WarmthVibe
    public var completedAt: String?

    public init(
        preferredName: String = "",
        currentFocus: String = "",
        voiceVibe: VoiceVibe = .deadpan,
        boundariesVibe: BoundariesVibe = .balanced,
        warmthVibe: WarmthVibe = .grounded,
        completedAt: String? = nil
    ) {
        self.preferredName = preferredName
        self.currentFocus = currentFocus
        self.voiceVibe = voiceVibe
        self.boundariesVibe = boundariesVibe
        self.warmthVibe = warmthVibe
        self.completedAt = completedAt
    }
}

public struct CalibratedSetup: Equatable, Sendable {
    public let sliders: PersonalitySliders
    public let dailyNudgeBudget: Int
    public let previewLine: String
}

public enum OnboardingCalibrator {
    public static func calibrate(
        voice: VoiceVibe,
        boundaries: BoundariesVibe,
        warmth: WarmthVibe,
        name: String = ""
    ) -> CalibratedSetup {
        let (verbosity, baseSnark): (Int, Int) = switch voice {
        case .deadpan: (20, 70)
        case .warm: (45, 35)
        case .analytical: (75, 55)
        }

        let proactivity: Int = switch boundaries {
        case .quiet: 12
        case .balanced: 50
        case .proactive: 85
        }

        let (warmthLevel, snarkOffset): (Int, Int) = switch warmth {
        case .honest: (20, 15)
        case .grounded: (55, 0)
        case .supportive: (85, -15)
        }

        let sliders = PersonalitySliders(
            verbosity: verbosity,
            snark: baseSnark + snarkOffset,
            proactivity: proactivity,
            warmth: warmthLevel
        )
        let budget = LocalProactivityEngine.dailyBudget(for: proactivity)
        let preview = previewReaction(
            voice: voice,
            boundaries: boundaries,
            warmth: warmth,
            name: name
        )
        return CalibratedSetup(
            sliders: sliders,
            dailyNudgeBudget: budget,
            previewLine: preview
        )
    }

    public static func previewReaction(
        voice: VoiceVibe,
        boundaries: BoundariesVibe,
        warmth: WarmthVibe,
        name: String
    ) -> String {
        let who = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefix = who.isEmpty ? "Understood." : "Noted, \(who)."
        switch (voice, warmth) {
        case (.deadpan, .honest):
            return "\(prefix) Short sentences, zero fluff, and I won't pretend a bad idea is smart."
        case (.deadpan, .grounded):
            return "\(prefix) Dry wit ready—and I'll tap your shoulder only when it counts."
        case (.deadpan, .supportive):
            return "\(prefix) Quiet, steady check-ins without turning into a loud notification feed."
        case (.warm, .honest):
            return "\(prefix) Easy to talk to, but still honest when your schedule gets overcommitted."
        case (.warm, .grounded):
            return "\(prefix) Looking out for the moments you mention, minus the noise."
        case (.warm, .supportive):
            return "\(prefix) Here in your corner with warm follow-ups when your day gets heavy."
        case (.analytical, .honest):
            return "\(prefix) Sharp breakdowns, clear priorities, and zero unsolicited cheerleading."
        case (.analytical, .grounded):
            return "\(prefix) Structured thinking with timely nudges when priorities drift."
        case (.analytical, .supportive):
            return "\(prefix) Thorough context tracking tuned to keep \(boundaries == .quiet ? "things calm" : "you steady")."
        }
    }

    public static func fallbackGreeting(
        name: String,
        focus: String,
        sliders: PersonalitySliders
    ) -> String {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanFocus = focus.trimmingCharacters(in: .whitespacesAndNewlines)
        let intro = cleanName.isEmpty ? "Ready." : "Hey \(cleanName)."

        if !cleanFocus.isEmpty {
            if sliders.snark >= 65 {
                return "\(intro) Keeping \"\(cleanFocus)\" on my radar so you don't quietly forget it."
            }
            if sliders.warmth >= 65 {
                return "\(intro) I'll keep \"\(cleanFocus)\" close by today—just speak or type whenever you're ready."
            }
            return "\(intro) Noted \"\(cleanFocus)\" in your Living Memory. Speak or type below."
        }

        if sliders.snark >= 65 {
            return "\(intro) Calibrated and listening—zero $999/mo hardware required."
        }
        if sliders.warmth >= 65 {
            return "\(intro) Good to meet you. I'm tuned to your pace and ready whenever you are."
        }
        return "\(intro) Calibration saved. Tap the mic or type below."
    }
}

public final class OnboardingStore: @unchecked Sendable {
    private let defaults: UserDefaults
    private static let completedKey = "parasocial.onboarding.completed"
    private static let profileKey = "parasocial.onboarding.profile"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var hasCompletedOnboarding: Bool {
        defaults.bool(forKey: Self.completedKey)
    }

    public func loadProfile() -> OnboardingProfile {
        guard let data = defaults.data(forKey: Self.profileKey),
              let decoded = try? JSONDecoder().decode(OnboardingProfile.self, from: data) else {
            return OnboardingProfile()
        }
        return decoded
    }

    public func saveProfile(_ profile: OnboardingProfile) {
        if let data = try? JSONEncoder().encode(profile) {
            defaults.set(data, forKey: Self.profileKey)
        }
    }

    public func markCompleted(_ profile: OnboardingProfile) {
        var finalized = profile
        finalized.completedAt = ISO8601DateFormatter().string(from: Date())
        saveProfile(finalized)
        defaults.set(true, forKey: Self.completedKey)
    }

    public func resetOnboarding() {
        defaults.set(false, forKey: Self.completedKey)
    }
}
