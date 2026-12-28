import Foundation

public struct PersonalitySliders: Codable, Equatable, Sendable {
    public var verbosity: Int
    public var snark: Int
    public var proactivity: Int
    public var warmth: Int

    public init(
        verbosity: Int = 25,
        snark: Int = 70,
        proactivity: Int = 40,
        warmth: Int = 30
    ) {
        self.verbosity = Self.clamp(verbosity)
        self.snark = Self.clamp(snark)
        self.proactivity = Self.clamp(proactivity)
        self.warmth = Self.clamp(warmth)
    }

    public static func clamp(_ value: Int) -> Int {
        max(0, min(100, value))
    }

    public static func snappedToFive(_ value: Double) -> Int {
        let rounded = Int((value / 5.0).rounded()) * 5
        return clamp(rounded)
    }

    public static let presets: [String: PersonalitySliders] = [
        "DISTANT": PersonalitySliders(verbosity: 15, snark: 20, proactivity: 10, warmth: 15),
        "INTERN": PersonalitySliders(verbosity: 65, snark: 10, proactivity: 55, warmth: 75),
        "CRITIC": PersonalitySliders(verbosity: 25, snark: 85, proactivity: 45, warmth: 20),
        "OBSESSED": PersonalitySliders(verbosity: 80, snark: 40, proactivity: 95, warmth: 85)
    ]
}

public struct FeedMessage: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let createdAt: String
    public let role: String
    public let content: String
    public let tier: Int
    public let triggerReason: String
    public let unread: Bool

    public init(
        id: String = UUID().uuidString,
        createdAt: String = ISO8601DateFormatter().string(from: Date()),
        role: String,
        content: String,
        tier: Int = 0,
        triggerReason: String = "direct",
        unread: Bool = false
    ) {
        self.id = id
        self.createdAt = createdAt
        self.role = role
        self.content = content
        self.tier = tier
        self.triggerReason = triggerReason
        self.unread = unread
    }

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case role
        case content
        case tier
        case triggerReason = "trigger_reason"
        case unread
    }
}
