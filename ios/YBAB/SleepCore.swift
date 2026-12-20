import Foundation

enum SleepType: String, Codable, CaseIterable, Identifiable {
    case nap, night
    var id: String { rawValue }
    var label: String { self == .night ? "Night sleep" : "Nap" }
    var shortLabel: String { self == .night ? "Night" : "Nap" }
}

enum SleepLocation: String, Codable, CaseIterable, Identifiable {
    case crib, bassinet, contact, stroller, car, carrier
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

enum SleepQuality: String, Codable, CaseIterable, Identifiable {
    case peaceful, restless, fussy
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

struct WakeWindow: Equatable {
    var minMinutes: Int
    var maxMinutes: Int
    var ageLabel: String

    var rangeLabel: String {
        "\(SleepMath.formatMinutes(minMinutes))–\(SleepMath.formatMinutes(maxMinutes))"
    }
}

struct NapWindowPrediction: Equatable {
    var window: WakeWindow
    var lastSleepEndedAt: Date?
    var windowStart: Date?
    var windowEnd: Date?
    var isSleeping: Bool
    var headline: String
    var detail: String
}

struct SleepSummary: Equatable {
    var totalMinutes: Int
    var napCount: Int
    var nightCount: Int
    var longestStretchMinutes: Int
    var sessionCount: Int
}

enum SleepMath {
    static func wakeWindow(ageDays: Int, ageMonths: Int) -> WakeWindow {
        if ageDays <= 56 {
            return WakeWindow(minMinutes: 45, maxMinutes: 60, ageLabel: "0–8 weeks")
        }
        if ageMonths <= 3 {
            return WakeWindow(minMinutes: 60, maxMinutes: 90, ageLabel: "2–3 months")
        }
        if ageMonths <= 5 {
            return WakeWindow(minMinutes: 90, maxMinutes: 120, ageLabel: "4–5 months")
        }
        if ageMonths <= 7 {
            return WakeWindow(minMinutes: 120, maxMinutes: 150, ageLabel: "6–7 months")
        }
        if ageMonths <= 10 {
            return WakeWindow(minMinutes: 150, maxMinutes: 210, ageLabel: "8–10 months")
        }
        if ageMonths <= 14 {
            return WakeWindow(minMinutes: 180, maxMinutes: 240, ageLabel: "11–14 months")
        }
        return WakeWindow(minMinutes: 240, maxMinutes: 330, ageLabel: "15 months+")
    }

    static func wakeWindow(dateOfBirth: String, today: Date = Date(), dueDate: String? = nil, useCorrected: Bool = false) -> WakeWindow {
        let age = AgeMath.calculateAge(dateOfBirth: dateOfBirth, today: today, dueDate: dueDate, useCorrected: useCorrected)
        let days = age.correctedDays ?? age.days
        let months: Int
        if age.usingCorrected, let dueDate {
            months = AgeMath.completedMonths(from: AgeMath.parseDate(dueDate), to: AgeMath.startOfDay(today))
        } else {
            months = AgeMath.completedMonths(from: AgeMath.parseDate(dateOfBirth), to: AgeMath.startOfDay(today))
        }
        return wakeWindow(ageDays: days, ageMonths: months)
    }

    static func durationMinutes(startedAt: Date, endedAt: Date?, stored: Int? = nil, now: Date = Date()) -> Int {
        if let stored, endedAt != nil { return max(0, stored) }
        let end = endedAt ?? now
        return max(0, Int(end.timeIntervalSince(startedAt) / 60.0))
    }

    static func lastCompletedSleep(_ logs: [SleepLog]) -> SleepLog? {
        logs.filter { $0.endedAt != nil }.sorted { ($0.endedAt ?? $0.startedAt) > ($1.endedAt ?? $1.startedAt) }.first
    }

    static func activeSleep(_ logs: [SleepLog]) -> SleepLog? {
        logs.filter { $0.endedAt == nil }.sorted { $0.startedAt > $1.startedAt }.first
    }

    static func predictNapWindow(
        dateOfBirth: String,
        sleeps: [SleepLog],
        now: Date = Date(),
        dueDate: String? = nil,
        useCorrected: Bool = false,
        calendar: Calendar = .current
    ) -> NapWindowPrediction {
        let window = wakeWindow(dateOfBirth: dateOfBirth, today: now, dueDate: dueDate, useCorrected: useCorrected)
        if activeSleep(sleeps) != nil {
            return NapWindowPrediction(
                window: window,
                lastSleepEndedAt: lastCompletedSleep(sleeps)?.endedAt,
                windowStart: nil,
                windowEnd: nil,
                isSleeping: true,
                headline: "Sleeping now",
                detail: "Wake window \(window.rangeLabel) · \(window.ageLabel)"
            )
        }
        guard let ended = lastCompletedSleep(sleeps)?.endedAt else {
            return NapWindowPrediction(
                window: window,
                lastSleepEndedAt: nil,
                windowStart: nil,
                windowEnd: nil,
                isSleeping: false,
                headline: "Log a sleep to predict the next nap",
                detail: "Wake window \(window.rangeLabel) · \(window.ageLabel)"
            )
        }
        let start = ended.addingTimeInterval(TimeInterval(window.minMinutes * 60))
        let end = ended.addingTimeInterval(TimeInterval(window.maxMinutes * 60))
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        let range = "\(formatter.string(from: start))–\(formatter.string(from: end))"
        if now < start {
            let minutes = max(1, Int(ceil(start.timeIntervalSince(now) / 60.0)))
            return NapWindowPrediction(
                window: window,
                lastSleepEndedAt: ended,
                windowStart: start,
                windowEnd: end,
                isSleeping: false,
                headline: "Ideal nap window in \(minutes)m (\(range))",
                detail: "Wake window \(window.rangeLabel) · \(window.ageLabel)"
            )
        }
        return NapWindowPrediction(
            window: window,
            lastSleepEndedAt: ended,
            windowStart: start,
            windowEnd: end,
            isSleeping: false,
            headline: "Ready for nap now",
            detail: now <= end ? "Ideal window \(range) · \(window.ageLabel)" : "Wake window \(window.rangeLabel) · \(window.ageLabel)"
        )
    }

    static func summary(logs: [SleepLog], now: Date = Date()) -> SleepSummary {
        let completed = logs.filter { $0.endedAt != nil }
        let durations = completed.map { durationMinutes(startedAt: $0.startedAt, endedAt: $0.endedAt, stored: $0.durationMinutes, now: now) }
        return SleepSummary(
            totalMinutes: durations.reduce(0, +),
            napCount: completed.filter { $0.sleepType == .nap }.count,
            nightCount: completed.filter { $0.sleepType == .night }.count,
            longestStretchMinutes: durations.max() ?? 0,
            sessionCount: completed.count
        )
    }

    static func formatMinutes(_ minutes: Int) -> String {
        TrackerMath.formatDuration(minutes * 60)
    }

    static func detail(for log: SleepLog, now: Date = Date()) -> String {
        var bits = [log.sleepType.label]
        if log.endedAt == nil {
            bits.append("in progress")
        } else {
            bits.append(formatMinutes(durationMinutes(startedAt: log.startedAt, endedAt: log.endedAt, stored: log.durationMinutes, now: now)))
        }
        if let location = log.location { bits.append(location.label) }
        if let quality = log.quality { bits.append(quality.label) }
        return bits.joined(separator: " · ")
    }

    static func overlapsDay(_ log: SleepLog, day: Date, calendar: Calendar = .current) -> Bool {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? day
        let sleepEnd = log.endedAt ?? Date()
        return log.startedAt < end && sleepEnd > start
    }
}
