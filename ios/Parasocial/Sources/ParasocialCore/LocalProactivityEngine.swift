import Foundation
#if canImport(UserNotifications)
import UserNotifications
#endif

public struct ScheduledMoment: Equatable, Sendable {
    public let id: String
    public let sourceText: String
    public let title: String
    public let body: String
    public let fireDate: Date

    public init(
        id: String = UUID().uuidString,
        sourceText: String,
        title: String,
        body: String,
        fireDate: Date
    ) {
        self.id = id
        self.sourceText = sourceText
        self.title = title
        self.body = body
        self.fireDate = fireDate
    }
}

public final class LocalProactivityEngine: @unchecked Sendable {
    private let defaults: UserDefaults
    private static let budgetCountPrefix = "parasocial.nudge_count."
    private static let quietStartKey = "parasocial.quiet_hours_start"
    private static let quietEndKey = "parasocial.quiet_hours_end"
    private static let budgetOverrideKey = "parasocial.daily_budget_override"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var quietHoursStart: Int {
        get {
            defaults.object(forKey: Self.quietStartKey) as? Int ?? 22
        }
        set {
            defaults.set(((newValue % 24) + 24) % 24, forKey: Self.quietStartKey)
        }
    }

    public var quietHoursEnd: Int {
        get {
            defaults.object(forKey: Self.quietEndKey) as? Int ?? 8
        }
        set {
            defaults.set(((newValue % 24) + 24) % 24, forKey: Self.quietEndKey)
        }
    }

    public var dailyBudgetOverride: Int? {
        get {
            defaults.object(forKey: Self.budgetOverrideKey) as? Int
        }
        set {
            if let val = newValue {
                defaults.set(max(0, min(50, val)), forKey: Self.budgetOverrideKey)
            } else {
                defaults.removeObject(forKey: Self.budgetOverrideKey)
            }
        }
    }

    public static func dailyBudget(for proactivity: Int) -> Int {
        let clamped = PersonalitySliders.clamp(proactivity)
        if clamped < 10 { return 0 }
        return max(1, Int((Double(clamped) / 100.0 * 8.0).rounded()))
    }

    public func effectiveDailyBudget(for proactivity: Int) -> Int {
        dailyBudgetOverride ?? Self.dailyBudget(for: proactivity)
    }

    public static func isWithinQuietHours(
        date: Date,
        startHour: Int,
        endHour: Int,
        calendar: Calendar = .current
    ) -> Bool {
        if startHour == endHour { return false }
        let hour = calendar.component(.hour, from: date)
        if startHour < endHour {
            return hour >= startHour && hour < endHour
        }
        return hour >= startHour || hour < endHour
    }

    public func sentCountToday(now: Date = Date()) -> Int {
        defaults.integer(forKey: Self.dayKey(for: now))
    }

    public func canScheduleToday(proactivity: Int, now: Date = Date()) -> Bool {
        let budget = effectiveDailyBudget(for: proactivity)
        return sentCountToday(now: now) < budget
    }

    public static func extractScheduledMoment(
        from text: String,
        sliders: PersonalitySliders,
        now: Date = Date()
    ) -> ScheduledMoment? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        let eventKeywords = ["meeting", "call", "interview", "dentist", "doctor", "flight", "gym", "demo"]
        guard eventKeywords.contains(where: { lower.contains($0) }) else {
            return nil
        }

        let calendar = Calendar.current
        var fireDate = now.addingTimeInterval(3600 * 3)

        // Match "at 3pm", "at 3:30 pm", "at 15:00"
        let pattern = #"at\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)?"#
        if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
           let match = regex.firstMatch(in: lower, range: NSRange(lower.startIndex..., in: lower)),
           let hourRange = Range(match.range(at: 1), in: lower),
           var hour = Int(lower[hourRange]) {
            var minute = 0
            if match.range(at: 2).location != NSNotFound,
               let minRange = Range(match.range(at: 2), in: lower) {
                minute = Int(lower[minRange]) ?? 0
            }
            if match.range(at: 3).location != NSNotFound,
               let ampmRange = Range(match.range(at: 3), in: lower) {
                let ampm = lower[ampmRange]
                if ampm == "pm" && hour < 12 { hour += 12 }
                if ampm == "am" && hour == 12 { hour = 0 }
            }
            var comps = calendar.dateComponents([.year, .month, .day], from: now)
            comps.hour = hour
            comps.minute = minute
            if let eventDate = calendar.date(from: comps) {
                // Schedule a check-in callback +2 hours after the mentioned event (minimum 10 min from now)
                let callback = eventDate.addingTimeInterval(2 * 3600)
                fireDate = callback > now ? callback : now.addingTimeInterval(600)
            }
        }

        let body = formatFollowUpBody(sourceText: trimmed, sliders: sliders)
        return ScheduledMoment(
            sourceText: trimmed,
            title: "Parasocial",
            body: body,
            fireDate: fireDate
        )
    }

    public static func formatFollowUpBody(sourceText: String, sliders: PersonalitySliders) -> String {
        let snippet = String(sourceText.prefix(64))
        if sliders.snark >= 65 {
            return "Survive \"\(snippet)\", or should I pretend it didn't happen?"
        }
        if sliders.warmth >= 65 {
            return "Checking in on how \"\(snippet)\" went today."
        }
        return "Follow-up on: \(snippet)"
    }

    @discardableResult
    public func scheduleIfAllowed(
        for text: String,
        sliders: PersonalitySliders,
        now: Date = Date()
    ) async -> ScheduledMoment? {
        guard canScheduleToday(proactivity: sliders.proactivity, now: now) else {
            return nil
        }
        guard let moment = Self.extractScheduledMoment(from: text, sliders: sliders, now: now) else {
            return nil
        }

        let key = Self.dayKey(for: now)
        defaults.set(sentCountToday(now: now) + 1, forKey: key)

        #if canImport(UserNotifications) && os(iOS)
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if granted {
            let content = UNMutableNotificationContent()
            content.title = moment.title
            content.body = moment.body
            content.sound = .default

            let interval = max(5.0, moment.fireDate.timeIntervalSince(now))
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            let req = UNNotificationRequest(identifier: moment.id, content: content, trigger: trigger)
            try? await center.add(req)
        }
        #endif

        return moment
    }

    private static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return budgetCountPrefix + formatter.string(from: date)
    }
}
