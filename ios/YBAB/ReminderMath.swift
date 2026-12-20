import Foundation

struct ReminderSettings: Codable, Equatable {
    var vitaminDEnabled: Bool
    var vitaminDHour: Int
    var vitaminDMinute: Int
    var nextFeedEnabled: Bool
    var nextFeedHours: Double
    var napWindowEnabled: Bool
    var napLeadMinutes: Int

    static let `default` = ReminderSettings(
        vitaminDEnabled: false,
        vitaminDHour: 9,
        vitaminDMinute: 0,
        nextFeedEnabled: false,
        nextFeedHours: 3,
        napWindowEnabled: false,
        napLeadMinutes: 10
    )

    static let storageKey = "ybab.reminders.settings"

    static func load(defaults: UserDefaults = .standard) -> ReminderSettings {
        guard let data = defaults.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode(ReminderSettings.self, from: data) else {
            return .default
        }
        return saved.normalized()
    }

    func save(defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(normalized()) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }

    func normalized() -> ReminderSettings {
        var next = self
        next.vitaminDHour = min(23, max(0, vitaminDHour))
        next.vitaminDMinute = min(59, max(0, vitaminDMinute))
        next.nextFeedHours = min(8, max(1, nextFeedHours))
        next.napLeadMinutes = min(45, max(0, napLeadMinutes))
        return next
    }
}

enum ReminderIdentifier {
    static let vitaminD = "ybab.reminder.vitaminD"
    static let nextFeed = "ybab.reminder.nextFeed"
    static let napWindow = "ybab.reminder.napWindow"
}

struct ScheduledLocalReminder: Equatable {
    var identifier: String
    var title: String
    var body: String
    var fireDate: Date?
    var hour: Int?
    var minute: Int?
    var repeatsDaily: Bool
}

enum ReminderMath {
    static func vitaminDComponents(hour: Int, minute: Int) -> DateComponents {
        var comps = DateComponents()
        comps.hour = min(23, max(0, hour))
        comps.minute = min(59, max(0, minute))
        return comps
    }

    static func nextFeedFireDate(lastFeedAt: Date?, intervalHours: Double, now: Date = Date()) -> Date? {
        guard let lastFeedAt else { return nil }
        let hours = min(8, max(1, intervalHours))
        let fire = lastFeedAt.addingTimeInterval(hours * 3600)
        return fire > now ? fire : nil
    }

    static func napWindowFireDate(windowStart: Date?, leadMinutes: Int, isSleeping: Bool, now: Date = Date()) -> Date? {
        guard !isSleeping, let windowStart else { return nil }
        let lead = TimeInterval(min(45, max(0, leadMinutes)) * 60)
        let fire = windowStart.addingTimeInterval(-lead)
        if fire > now { return fire }
        if windowStart > now { return now.addingTimeInterval(60) }
        return nil
    }

    static func plannedReminders(
        settings: ReminderSettings,
        lastFeedAt: Date?,
        napWindowStart: Date?,
        isSleeping: Bool,
        now: Date = Date()
    ) -> [ScheduledLocalReminder] {
        let settings = settings.normalized()
        var planned: [ScheduledLocalReminder] = []
        if settings.vitaminDEnabled {
            planned.append(
                ScheduledLocalReminder(
                    identifier: ReminderIdentifier.vitaminD,
                    title: "Vitamin D drop",
                    body: "Time for today’s Vitamin D drop in Little Bean.",
                    fireDate: nil,
                    hour: settings.vitaminDHour,
                    minute: settings.vitaminDMinute,
                    repeatsDaily: true
                )
            )
        }
        if settings.nextFeedEnabled, let fire = nextFeedFireDate(lastFeedAt: lastFeedAt, intervalHours: settings.nextFeedHours, now: now) {
            planned.append(
                ScheduledLocalReminder(
                    identifier: ReminderIdentifier.nextFeed,
                    title: "Next feed",
                    body: "It may be time for the next feed.",
                    fireDate: fire,
                    hour: nil,
                    minute: nil,
                    repeatsDaily: false
                )
            )
        }
        if settings.napWindowEnabled, let fire = napWindowFireDate(windowStart: napWindowStart, leadMinutes: settings.napLeadMinutes, isSleeping: isSleeping, now: now) {
            planned.append(
                ScheduledLocalReminder(
                    identifier: ReminderIdentifier.napWindow,
                    title: "Ideal nap window",
                    body: "The next ideal nap window is approaching.",
                    fireDate: fire,
                    hour: nil,
                    minute: nil,
                    repeatsDaily: false
                )
            )
        }
        return planned
    }
}
