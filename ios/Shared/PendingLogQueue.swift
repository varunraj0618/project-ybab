import Foundation

enum PendingLogKind: String, Codable {
    case feed, diaper, pump, solid, sleep, activity
}

struct PendingTrackerLog: Codable, Identifiable, Equatable {
    var id: UUID
    var kind: PendingLogKind
    var createdAt: Date
    var feedType: String?
    var quantityMl: Double?
    var startedAt: Date?
    var endedAt: Date?
    var durationSeconds: Int?
    var diaperType: String?
    var changedAt: Date?
    var leftMl: Double?
    var rightMl: Double?
    var totalMl: Double?
    var notes: String
    var uploaded: Bool
    var foodName: String? = nil
    var foodCategory: String? = nil
    var preparation: String? = nil
    var portion: String? = nil
    var preference: String? = nil
    var allergens: [String]? = nil
    var reaction: String? = nil
    var reactionNotes: String? = nil
    var loggedAt: Date? = nil
    var sleepType: String? = nil
    var location: String? = nil
    var quality: String? = nil
    var sleepLogId: UUID? = nil
    var durationMinutes: Int? = nil
    var activityType: String? = nil
    var activityLogId: UUID? = nil

    static func feed(
        type: FeedType,
        startedAt: Date,
        endedAt: Date? = nil,
        quantityMl: Double?,
        notes: String,
        uploaded: Bool = false
    ) -> PendingTrackerLog {
        PendingTrackerLog(
            id: UUID(),
            kind: .feed,
            createdAt: Date(),
            feedType: type.rawValue,
            quantityMl: quantityMl,
            startedAt: startedAt,
            endedAt: endedAt,
            durationSeconds: endedAt.map { Int($0.timeIntervalSince(startedAt)) },
            diaperType: nil,
            changedAt: nil,
            leftMl: nil,
            rightMl: nil,
            totalMl: nil,
            notes: notes,
            uploaded: uploaded
        )
    }

    static func diaper(type: DiaperType, changedAt: Date, notes: String, uploaded: Bool = false) -> PendingTrackerLog {
        PendingTrackerLog(
            id: UUID(),
            kind: .diaper,
            createdAt: Date(),
            feedType: nil,
            quantityMl: nil,
            startedAt: nil,
            endedAt: nil,
            durationSeconds: nil,
            diaperType: type.rawValue,
            changedAt: changedAt,
            leftMl: nil,
            rightMl: nil,
            totalMl: nil,
            notes: notes,
            uploaded: uploaded
        )
    }

    static func pump(
        startedAt: Date,
        endedAt: Date?,
        leftMl: Double?,
        rightMl: Double?,
        totalMl: Double?,
        notes: String,
        uploaded: Bool = false
    ) -> PendingTrackerLog {
        PendingTrackerLog(
            id: UUID(),
            kind: .pump,
            createdAt: Date(),
            feedType: nil,
            quantityMl: nil,
            startedAt: startedAt,
            endedAt: endedAt,
            durationSeconds: endedAt.map { Int($0.timeIntervalSince(startedAt)) },
            diaperType: nil,
            changedAt: nil,
            leftMl: leftMl,
            rightMl: rightMl,
            totalMl: totalMl,
            notes: notes,
            uploaded: uploaded
        )
    }

    static func solid(
        foodName: String,
        category: String,
        preparation: String,
        portion: String,
        preference: String,
        allergens: [String],
        reaction: String,
        reactionNotes: String,
        loggedAt: Date,
        notes: String,
        uploaded: Bool = false
    ) -> PendingTrackerLog {
        PendingTrackerLog(
            id: UUID(),
            kind: .solid,
            createdAt: Date(),
            feedType: nil,
            quantityMl: nil,
            startedAt: nil,
            endedAt: nil,
            durationSeconds: nil,
            diaperType: nil,
            changedAt: nil,
            leftMl: nil,
            rightMl: nil,
            totalMl: nil,
            notes: notes,
            uploaded: uploaded,
            foodName: foodName,
            foodCategory: category,
            preparation: preparation,
            portion: portion,
            preference: preference,
            allergens: allergens,
            reaction: reaction,
            reactionNotes: reactionNotes,
            loggedAt: loggedAt
        )
    }

    static func sleep(
        startedAt: Date,
        endedAt: Date?,
        sleepType: String,
        location: String?,
        quality: String?,
        notes: String,
        sleepLogId: UUID? = nil,
        uploaded: Bool = false
    ) -> PendingTrackerLog {
        let rowId = sleepLogId ?? UUID()
        return PendingTrackerLog(
            id: rowId,
            kind: .sleep,
            createdAt: Date(),
            feedType: nil,
            quantityMl: nil,
            startedAt: startedAt,
            endedAt: endedAt,
            durationSeconds: endedAt.map { Int($0.timeIntervalSince(startedAt)) },
            diaperType: nil,
            changedAt: nil,
            leftMl: nil,
            rightMl: nil,
            totalMl: nil,
            notes: notes,
            uploaded: uploaded,
            sleepType: sleepType,
            location: location,
            quality: quality,
            sleepLogId: rowId,
            durationMinutes: endedAt.map { max(0, Int($0.timeIntervalSince(startedAt) / 60.0)) }
        )
    }

    static func activity(
        startedAt: Date,
        endedAt: Date?,
        activityType: String,
        notes: String,
        activityLogId: UUID? = nil,
        uploaded: Bool = false
    ) -> PendingTrackerLog {
        let rowId = activityLogId ?? UUID()
        return PendingTrackerLog(
            id: rowId,
            kind: .activity,
            createdAt: Date(),
            feedType: nil,
            quantityMl: nil,
            startedAt: startedAt,
            endedAt: endedAt,
            durationSeconds: endedAt.map { Int($0.timeIntervalSince(startedAt)) },
            diaperType: nil,
            changedAt: nil,
            leftMl: nil,
            rightMl: nil,
            totalMl: nil,
            notes: notes,
            uploaded: uploaded,
            durationMinutes: endedAt.map { max(0, Int($0.timeIntervalSince(startedAt) / 60.0)) },
            activityType: activityType,
            activityLogId: rowId
        )
    }
}

enum PendingLogQueue {
    static let key = "ybab.pendingTrackerLogs"

    static func load(defaults: UserDefaults = .standard) -> [PendingTrackerLog] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([PendingTrackerLog].self, from: data)) ?? []
    }

    static func save(_ logs: [PendingTrackerLog], defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(logs) {
            defaults.set(data, forKey: key)
        }
    }

    static func enqueue(_ log: PendingTrackerLog, defaults: UserDefaults = .standard) {
        var logs = load(defaults: defaults)
        logs.append(log)
        save(logs, defaults: defaults)
    }

    static func unsynced(defaults: UserDefaults = .standard) -> [PendingTrackerLog] {
        load(defaults: defaults).filter { !$0.uploaded }
    }

    static func markUploaded(id: UUID, defaults: UserDefaults = .standard) {
        var logs = load(defaults: defaults)
        if let index = logs.firstIndex(where: { $0.id == id }) {
            logs[index].uploaded = true
        }
        save(logs.filter { !$0.uploaded }, defaults: defaults)
    }

    static func remove(id: UUID, defaults: UserDefaults = .standard) {
        save(load(defaults: defaults).filter { $0.id != id }, defaults: defaults)
    }

    static func clear(defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key)
    }
}

enum TrackerRuntimeStore {
    static let familyIdKey = "ybab.runtime.familyId"
    static let babyIdKey = "ybab.runtime.babyId"
    static let babyNameKey = "ybab.runtime.babyName"
    static let userIdKey = "ybab.runtime.userId"
    static let demoKey = "ybab.ios.demoMode"
    static let sessionKey = "ybab.ios.session"
    static let activeFeedStartKey = "ybab.runtime.activeFeedStart"
    static let activeFeedTypeKey = "ybab.runtime.activeFeedType"
    static let activeSleepStartKey = "ybab.runtime.activeSleepStart"
    static let activeSleepTypeKey = "ybab.runtime.activeSleepType"
    static let activeSleepIdKey = "ybab.runtime.activeSleepId"
    static let activeActivityStartKey = "ybab.runtime.activeActivityStart"
    static let activeActivityTypeKey = "ybab.runtime.activeActivityType"
    static let activeActivityIdKey = "ybab.runtime.activeActivityId"
    static let lastFeedAtKey = "ybab.runtime.lastFeedAt"
    static let lastFeedTypeKey = "ybab.runtime.lastFeedType"
    static let lastFeedDetailKey = "ybab.runtime.lastFeedDetail"
    static let confirmationKey = "ybab.runtime.confirmation"
    static let supabaseURLKey = "ybab.supabaseURL"
    static let supabaseAnonKey = "ybab.supabaseAnonKey"
    static let defaultSupabaseURL = "https://ubyikxxofaydkstwmcrf.supabase.co"

    static func persistContext(
        familyId: UUID?,
        babyId: UUID?,
        babyName: String,
        userId: UUID?,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(familyId?.uuidString, forKey: familyIdKey)
        defaults.set(babyId?.uuidString, forKey: babyIdKey)
        defaults.set(babyName, forKey: babyNameKey)
        defaults.set(userId?.uuidString, forKey: userIdKey)
    }

    static func persistActiveFeed(start: Date?, type: FeedType?, defaults: UserDefaults = .standard) {
        if let start, let type {
            defaults.set(start.timeIntervalSince1970, forKey: activeFeedStartKey)
            defaults.set(type.rawValue, forKey: activeFeedTypeKey)
        } else {
            defaults.removeObject(forKey: activeFeedStartKey)
            defaults.removeObject(forKey: activeFeedTypeKey)
        }
    }

    static func activeFeed(defaults: UserDefaults = .standard) -> (start: Date, type: FeedType)? {
        let interval = defaults.double(forKey: activeFeedStartKey)
        guard interval > 0, let type = FeedType(rawValue: defaults.string(forKey: activeFeedTypeKey) ?? "") else { return nil }
        return (Date(timeIntervalSince1970: interval), type)
    }

    static func persistActiveSleep(start: Date?, type: String?, id: UUID?, defaults: UserDefaults = .standard) {
        if let start, let type {
            defaults.set(start.timeIntervalSince1970, forKey: activeSleepStartKey)
            defaults.set(type, forKey: activeSleepTypeKey)
            defaults.set(id?.uuidString, forKey: activeSleepIdKey)
        } else {
            defaults.removeObject(forKey: activeSleepStartKey)
            defaults.removeObject(forKey: activeSleepTypeKey)
            defaults.removeObject(forKey: activeSleepIdKey)
        }
    }

    static func activeSleep(defaults: UserDefaults = .standard) -> (start: Date, type: String, id: UUID?)? {
        let interval = defaults.double(forKey: activeSleepStartKey)
        guard interval > 0, let type = defaults.string(forKey: activeSleepTypeKey), !type.isEmpty else { return nil }
        return (Date(timeIntervalSince1970: interval), type, UUID(uuidString: defaults.string(forKey: activeSleepIdKey) ?? ""))
    }

    static func persistActiveActivity(start: Date?, type: String?, id: UUID?, defaults: UserDefaults = .standard) {
        if let start, let type {
            defaults.set(start.timeIntervalSince1970, forKey: activeActivityStartKey)
            defaults.set(type, forKey: activeActivityTypeKey)
            defaults.set(id?.uuidString, forKey: activeActivityIdKey)
        } else {
            defaults.removeObject(forKey: activeActivityStartKey)
            defaults.removeObject(forKey: activeActivityTypeKey)
            defaults.removeObject(forKey: activeActivityIdKey)
        }
    }

    static func activeActivity(defaults: UserDefaults = .standard) -> (start: Date, type: String, id: UUID?)? {
        let interval = defaults.double(forKey: activeActivityStartKey)
        guard interval > 0, let type = defaults.string(forKey: activeActivityTypeKey), !type.isEmpty else { return nil }
        return (Date(timeIntervalSince1970: interval), type, UUID(uuidString: defaults.string(forKey: activeActivityIdKey) ?? ""))
    }

    static func persistLastFeed(at date: Date, type: String, detail: String, confirmation: String, defaults: UserDefaults = .standard) {
        defaults.set(date.timeIntervalSince1970, forKey: lastFeedAtKey)
        defaults.set(type, forKey: lastFeedTypeKey)
        defaults.set(detail, forKey: lastFeedDetailKey)
        defaults.set(confirmation, forKey: confirmationKey)
    }

    static func lastFeed(defaults: UserDefaults = .standard) -> (date: Date?, type: String, detail: String, confirmation: String) {
        let interval = defaults.double(forKey: lastFeedAtKey)
        return (
            interval > 0 ? Date(timeIntervalSince1970: interval) : nil,
            defaults.string(forKey: lastFeedTypeKey) ?? "Feed",
            defaults.string(forKey: lastFeedDetailKey) ?? "No feeds yet",
            defaults.string(forKey: confirmationKey) ?? ""
        )
    }

    static var isDemo: Bool { UserDefaults.standard.bool(forKey: demoKey) }

    static func babyName(defaults: UserDefaults = .standard) -> String {
        let name = defaults.string(forKey: babyNameKey) ?? ""
        return name.isEmpty ? "Baby" : name
    }

    static func familyId(defaults: UserDefaults = .standard) -> UUID? {
        UUID(uuidString: defaults.string(forKey: familyIdKey) ?? "")
    }

    static func babyId(defaults: UserDefaults = .standard) -> UUID? {
        UUID(uuidString: defaults.string(forKey: babyIdKey) ?? "")
    }
}
