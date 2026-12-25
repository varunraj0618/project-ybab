import Foundation

enum BabyActivityType: String, Codable, CaseIterable, Identifiable {
    case tummyTime = "tummy_time"
    case bath
    case storyTime = "story_time"
    case outdoorWalk = "outdoor_walk"
    case skinToSkin = "skin_to_skin"
    case play

    var id: String { rawValue }

    var label: String {
        switch self {
        case .tummyTime: return "Tummy Time"
        case .bath: return "Bath"
        case .storyTime: return "Story Time"
        case .outdoorWalk: return "Outdoor Walk"
        case .skinToSkin: return "Skin-to-Skin"
        case .play: return "Play"
        }
    }

    var shortLabel: String {
        switch self {
        case .tummyTime: return "Tummy"
        case .bath: return "Bath"
        case .storyTime: return "Story"
        case .outdoorWalk: return "Walk"
        case .skinToSkin: return "Skin"
        case .play: return "Play"
        }
    }
}

struct ActivitySummary: Equatable {
    var totalMinutes: Int
    var tummyMinutes: Int
    var sessionCount: Int
    var tummyCount: Int
    var byType: [BabyActivityType: Int]
}

enum ActivityMath {
    static let defaultTummyGoalMinutes = 20

    static func durationMinutes(startedAt: Date, endedAt: Date?, stored: Int? = nil, now: Date = Date()) -> Int {
        if let stored, endedAt != nil { return max(0, stored) }
        let end = endedAt ?? now
        return max(0, Int(end.timeIntervalSince(startedAt) / 60.0))
    }

    static func active(_ logs: [ActivityLog]) -> ActivityLog? {
        logs.filter { $0.endedAt == nil }.sorted { $0.startedAt > $1.startedAt }.first
    }

    static func summary(logs: [ActivityLog], now: Date = Date()) -> ActivitySummary {
        var byType: [BabyActivityType: Int] = [:]
        var total = 0
        var tummy = 0
        var tummyCount = 0
        var sessions = 0
        for log in logs {
            let minutes = durationMinutes(startedAt: log.startedAt, endedAt: log.endedAt, stored: log.durationMinutes, now: now)
            if log.endedAt == nil && minutes == 0 { continue }
            sessions += 1
            total += minutes
            byType[log.activityType, default: 0] += minutes
            if log.activityType == .tummyTime {
                tummy += minutes
                tummyCount += 1
            }
        }
        return ActivitySummary(
            totalMinutes: total,
            tummyMinutes: tummy,
            sessionCount: sessions,
            tummyCount: tummyCount,
            byType: byType
        )
    }

    static func tummyMinutesToday(_ logs: [ActivityLog], day: Date = Date(), now: Date = Date(), calendar: Calendar = .current) -> Int {
        let todays = logs.filter { calendar.isDate($0.startedAt, inSameDayAs: day) && $0.activityType == .tummyTime }
        return summary(logs: todays, now: now).tummyMinutes
    }

    static func formatMinutes(_ minutes: Int) -> String {
        TrackerMath.formatDuration(minutes * 60)
    }

    static func detail(for log: ActivityLog, now: Date = Date()) -> String {
        var bits = [log.activityType.label]
        if log.endedAt == nil {
            bits.append("in progress")
        } else {
            bits.append(formatMinutes(durationMinutes(startedAt: log.startedAt, endedAt: log.endedAt, stored: log.durationMinutes, now: now)))
        }
        return bits.joined(separator: " · ")
    }

    static func overlapsDay(_ log: ActivityLog, day: Date, calendar: Calendar = .current) -> Bool {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? day
        let activityEnd = log.endedAt ?? Date()
        return log.startedAt < end && activityEnd > start
    }
}
