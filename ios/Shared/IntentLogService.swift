import ActivityKit
import Foundation

enum IntentLogOutcome: Equatable {
    case uploaded
    case queued
    case demoQueued
}

struct IntentLogResult: Equatable {
    var outcome: IntentLogOutcome
    var dialog: String
    var babyName: String
}

enum IntentLogService {
    static func logPresetFeed(amountMl: Double) async -> IntentLogResult {
        let milk = FeedPresetStore.defaultMilkKind()
        let unit = FeedPresetStore.savedUnit()
        let intent = NormalizedFeedIntent(
            feedType: milk.feedType,
            quantityMl: amountMl,
            unit: unit,
            startTimer: false,
            notes: "",
            displaySummary: "\(TrackerMath.compactQuantity(amountMl, unit: unit)) \(milk.feedType.shortLabel)",
            spokenMilk: milk.spokenLabel
        )
        return await logNormalizedFeed(intent)
    }

    static func toggleMilkType() async -> BottleMilkKind {
        var kind = FeedPresetStore.defaultMilkKind()
        kind.toggle()
        FeedPresetStore.setDefaultMilkKind(kind)
        await refreshLiveActivity(confirmation: kind == .formula ? "Formula bottle" : "Breast milk bottle")
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        return kind
    }

    static func toggleNursing() async -> IntentLogResult {
        if TrackerRuntimeStore.activeFeed() != nil {
            return await stopFeedTimer()
        }
        TrackerRuntimeStore.persistActiveFeed(start: Date(), type: .breastNursingBoth)
        await refreshLiveActivity(confirmation: "Nursing started")
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let baby = TrackerRuntimeStore.babyName()
        return IntentLogResult(outcome: .queued, dialog: "Started a nursing feed for \(baby).", babyName: baby)
    }

    static func logNormalizedFeed(_ intent: NormalizedFeedIntent) async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        if intent.startTimer {
            TrackerRuntimeStore.persistActiveFeed(start: Date(), type: intent.feedType)
            await refreshLiveActivity(confirmation: "Started \(intent.feedType.label)")
            NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
            let qty = intent.quantityMl.map { " for \(TrackerMath.compactQuantity($0, unit: intent.unit)) of \(intent.spokenMilk)" } ?? ""
            return IntentLogResult(
                outcome: .queued,
                dialog: "Started a \(intent.feedType.label.lowercased())\(qty) in Little Bean.",
                babyName: baby
            )
        }

        let startedAt = Date()
        let pending = PendingTrackerLog.feed(
            type: intent.feedType,
            startedAt: startedAt,
            quantityMl: intent.quantityMl,
            notes: intent.notes
        )
        let outcome = await persist(pending)
        let detail = intent.displaySummary
        TrackerRuntimeStore.persistLastFeed(
            at: startedAt,
            type: intent.feedType.shortLabel,
            detail: detail,
            confirmation: "Logged \(detail)"
        )
        await refreshLiveActivity(confirmation: "Logged \(detail)")
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)

        let qtyPhrase: String
        if let ml = intent.quantityMl {
            qtyPhrase = "\(TrackerMath.compactQuantity(ml, unit: intent.unit)) of \(intent.spokenMilk)"
        } else {
            qtyPhrase = intent.feedType.label.lowercased()
        }
        let suffix = outcome == .uploaded ? "and updated your Live Activity." : "Saved on this iPhone and updated your Live Activity."
        return IntentLogResult(
            outcome: outcome,
            dialog: "Logged \(qtyPhrase) for \(baby) \(suffix)",
            babyName: baby
        )
    }

    static func stopFeedTimer() async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        guard let active = TrackerRuntimeStore.activeFeed() else {
            return IntentLogResult(outcome: .queued, dialog: "There is no feed timer running in Little Bean.", babyName: baby)
        }
        let endedAt = Date()
        let pending = PendingTrackerLog.feed(
            type: active.type,
            startedAt: active.start,
            endedAt: endedAt,
            quantityMl: nil,
            notes: ""
        )
        let outcome = await persist(pending)
        TrackerRuntimeStore.persistActiveFeed(start: nil, type: nil)
        let seconds = Int(endedAt.timeIntervalSince(active.start))
        let detail = "\(active.type.shortLabel) · \(TrackerMath.formatDuration(seconds))"
        TrackerRuntimeStore.persistLastFeed(at: active.start, type: active.type.shortLabel, detail: detail, confirmation: "Saved \(detail)")
        await refreshLiveActivity(confirmation: "Saved \(detail)")
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let suffix = outcome == .uploaded ? "and updated your Live Activity." : "Saved on this iPhone and updated your Live Activity."
        return IntentLogResult(
            outcome: outcome,
            dialog: "Finished the \(active.type.label.lowercased()) for \(baby) after \(TrackerMath.formatDuration(seconds)) \(suffix)",
            babyName: baby
        )
    }

    static func logDiaper(type: DiaperType, notes: String) async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        let pending = PendingTrackerLog.diaper(type: type, changedAt: Date(), notes: notes)
        let outcome = await persist(pending)
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let suffix = outcome == .uploaded ? "" : " Saved on this iPhone."
        return IntentLogResult(
            outcome: outcome,
            dialog: "Logged a \(type.label.lowercased()) diaper for \(baby).\(suffix)",
            babyName: baby
        )
    }

    static func logPump(amount: Double?, left: Double?, right: Double?, unit: VolumeUnit, durationMinutes: Int?, notes: String) async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        let leftMl = left.map { TrackerMath.millilitres(from: $0, unit: unit) }
        let rightMl = right.map { TrackerMath.millilitres(from: $0, unit: unit) }
        let totalMl: Double?
        if let amount {
            totalMl = TrackerMath.millilitres(from: amount, unit: unit)
        } else if leftMl != nil || rightMl != nil {
            totalMl = (leftMl ?? 0) + (rightMl ?? 0)
        } else {
            totalMl = nil
        }
        let endedAt = Date()
        let startedAt = durationMinutes.map { endedAt.addingTimeInterval(TimeInterval(-$0 * 60)) } ?? endedAt
        let pending = PendingTrackerLog.pump(
            startedAt: startedAt,
            endedAt: endedAt,
            leftMl: leftMl,
            rightMl: rightMl,
            totalMl: totalMl,
            notes: notes
        )
        let outcome = await persist(pending)
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let qty = totalMl.map { TrackerMath.compactQuantity($0, unit: unit) } ?? "a pump session"
        let suffix = outcome == .uploaded ? "" : " Saved on this iPhone."
        return IntentLogResult(
            outcome: outcome,
            dialog: "Logged \(qty) pump for \(baby).\(suffix)",
            babyName: baby
        )
    }

    static func startSleep(typeRaw: String) async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        if TrackerRuntimeStore.activeSleep() != nil {
            return IntentLogResult(outcome: .queued, dialog: "\(baby) is already sleeping in Little Bean.", babyName: baby)
        }
        let type = typeRaw == "night" ? "night" : "nap"
        let start = Date()
        let sleepId = UUID()
        TrackerRuntimeStore.persistActiveSleep(start: start, type: type, id: sleepId)
        let pending = PendingTrackerLog.sleep(startedAt: start, endedAt: nil, sleepType: type, location: nil, quality: nil, notes: "", sleepLogId: sleepId)
        let outcome = await persist(pending)
        await refreshLiveActivity(confirmation: type == "night" ? "Night sleep started" : "Nap started")
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let label = type == "night" ? "night sleep" : "a nap"
        return IntentLogResult(outcome: outcome, dialog: "Started \(label) for \(baby) in Little Bean.", babyName: baby)
    }

    static func endSleep(location: String? = nil, quality: String? = nil, notes: String = "") async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        guard let active = TrackerRuntimeStore.activeSleep() else {
            return IntentLogResult(outcome: .queued, dialog: "There is no sleep timer running in Little Bean.", babyName: baby)
        }
        let ended = Date()
        let pending = PendingTrackerLog.sleep(
            startedAt: active.start,
            endedAt: ended,
            sleepType: active.type,
            location: location,
            quality: quality,
            notes: notes,
            sleepLogId: active.id
        )
        let outcome = await persist(pending)
        TrackerRuntimeStore.persistActiveSleep(start: nil, type: nil, id: nil)
        await refreshLiveActivity(confirmation: "Sleep saved")
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let minutes = max(0, Int(ended.timeIntervalSince(active.start) / 60.0))
        let suffix = outcome == .uploaded ? "" : " Saved on this iPhone."
        return IntentLogResult(
            outcome: outcome,
            dialog: "Ended sleep for \(baby) after \(TrackerMath.formatDuration(minutes * 60)).\(suffix)",
            babyName: baby
        )
    }

    static func logSolid(foodName: String, notes: String = "") async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        let trimmed = foodName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.isEmpty ? "Solid meal" : trimmed
        let catalog = FirstFoodsCatalog.food(named: name)
        let pending = PendingTrackerLog.solid(
            foodName: catalog?.name ?? name,
            category: catalog?.category.rawValue ?? "combo",
            preparation: "puree",
            portion: "taste",
            preference: "liked",
            allergens: (catalog?.allergens ?? []).map(\.rawValue),
            reaction: "none",
            reactionNotes: "",
            loggedAt: Date(),
            notes: notes
        )
        let outcome = await persist(pending)
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let suffix = outcome == .uploaded ? "" : " Saved on this iPhone."
        return IntentLogResult(
            outcome: outcome,
            dialog: "Logged \(catalog?.name ?? name) for \(baby).\(suffix)",
            babyName: baby
        )
    }

    static func startTummyTime() async -> IntentLogResult {
        await startActivity(typeRaw: "tummy_time")
    }

    static func startActivity(typeRaw: String) async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        if TrackerRuntimeStore.activeActivity() != nil {
            return IntentLogResult(outcome: .queued, dialog: "An activity timer is already running in Little Bean.", babyName: baby)
        }
        let type = typeRaw.isEmpty ? "tummy_time" : typeRaw
        let start = Date()
        let activityId = UUID()
        TrackerRuntimeStore.persistActiveActivity(start: start, type: type, id: activityId)
        let pending = PendingTrackerLog.activity(startedAt: start, endedAt: nil, activityType: type, notes: "", activityLogId: activityId)
        let outcome = await persist(pending)
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let label = type.replacingOccurrences(of: "_", with: " ")
        return IntentLogResult(outcome: outcome, dialog: "Started \(label) for \(baby) in Little Bean.", babyName: baby)
    }

    static func logActivity(typeRaw: String, durationMinutes: Int?, notes: String = "") async -> IntentLogResult {
        let baby = TrackerRuntimeStore.babyName()
        if let active = TrackerRuntimeStore.activeActivity(), durationMinutes == nil {
            let ended = Date()
            let pending = PendingTrackerLog.activity(
                startedAt: active.start,
                endedAt: ended,
                activityType: active.type,
                notes: notes,
                activityLogId: active.id
            )
            let outcome = await persist(pending)
            TrackerRuntimeStore.persistActiveActivity(start: nil, type: nil, id: nil)
            NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
            let minutes = max(0, Int(ended.timeIntervalSince(active.start) / 60.0))
            let suffix = outcome == .uploaded ? "" : " Saved on this iPhone."
            let label = active.type.replacingOccurrences(of: "_", with: " ")
            return IntentLogResult(
                outcome: outcome,
                dialog: "Saved \(label) for \(baby) after \(TrackerMath.formatDuration(minutes * 60)).\(suffix)",
                babyName: baby
            )
        }
        let type = typeRaw.isEmpty ? "play" : typeRaw
        let ended = Date()
        let minutes = max(1, durationMinutes ?? 10)
        let started = ended.addingTimeInterval(TimeInterval(-minutes * 60))
        let pending = PendingTrackerLog.activity(startedAt: started, endedAt: ended, activityType: type, notes: notes)
        let outcome = await persist(pending)
        NotificationCenter.default.post(name: .ybabLogsDidChange, object: nil)
        let suffix = outcome == .uploaded ? "" : " Saved on this iPhone."
        let label = type.replacingOccurrences(of: "_", with: " ")
        return IntentLogResult(
            outcome: outcome,
            dialog: "Logged \(label) for \(baby) · \(minutes) min.\(suffix)",
            babyName: baby
        )
    }

    static func persist(_ log: PendingTrackerLog) async -> IntentLogOutcome {
        if TrackerRuntimeStore.isDemo {
            PendingLogQueue.enqueue(log)
            return .demoQueued
        }
        do {
            try await upload(log)
            return .uploaded
        } catch {
            PendingLogQueue.enqueue(log)
            return .queued
        }
    }

    static func upload(_ log: PendingTrackerLog) async throws {
        guard let token = storedAccessToken() else { throw IntentLogError.notSignedIn }
        guard let familyId = TrackerRuntimeStore.familyId(), let babyId = TrackerRuntimeStore.babyId() else {
            throw IntentLogError.missingFamily
        }
        switch log.kind {
        case .feed:
            var row: [String: Any] = [
                "started_at": ISO8601.string(log.startedAt ?? Date()),
                "feed_type": log.feedType ?? FeedType.breastMilkBottle.rawValue,
                "notes": log.notes,
            ]
            if let endedAt = log.endedAt {
                row["ended_at"] = ISO8601.string(endedAt)
                row["duration_seconds"] = log.durationSeconds ?? Int(endedAt.timeIntervalSince(log.startedAt ?? endedAt))
            }
            if let quantityMl = log.quantityMl { row["quantity_ml"] = quantityMl }
            try await insert(table: "feed_logs", token: token, familyId: familyId, babyId: babyId, row: row)
        case .diaper:
            let row: [String: Any] = [
                "changed_at": ISO8601.string(log.changedAt ?? Date()),
                "diaper_type": log.diaperType ?? DiaperType.wet.rawValue,
                "notes": log.notes,
            ]
            try await insert(table: "diaper_logs", token: token, familyId: familyId, babyId: babyId, row: row)
        case .pump:
            var row: [String: Any] = [
                "started_at": ISO8601.string(log.startedAt ?? Date()),
                "notes": log.notes,
            ]
            if let endedAt = log.endedAt {
                row["ended_at"] = ISO8601.string(endedAt)
                row["duration_seconds"] = log.durationSeconds ?? Int(endedAt.timeIntervalSince(log.startedAt ?? endedAt))
            }
            if let leftMl = log.leftMl { row["left_ml"] = leftMl }
            if let rightMl = log.rightMl { row["right_ml"] = rightMl }
            if let totalMl = log.totalMl { row["total_ml"] = totalMl }
            try await insert(table: "pump_logs", token: token, familyId: familyId, babyId: babyId, row: row)
        case .solid:
            let row: [String: Any] = [
                "logged_at": ISO8601.string(log.loggedAt ?? Date()),
                "food_name": log.foodName ?? "Solid meal",
                "food_category": log.foodCategory ?? "combo",
                "preparation": log.preparation ?? "puree",
                "portion": log.portion ?? "taste",
                "preference": log.preference ?? "neutral",
                "allergens": log.allergens ?? [],
                "reaction": log.reaction ?? "none",
                "reaction_notes": log.reactionNotes ?? "",
                "notes": log.notes,
            ]
            try await insert(table: "solid_logs", token: token, familyId: familyId, babyId: babyId, row: row)
        case .sleep:
            if let endedAt = log.endedAt, let sleepId = log.sleepLogId {
                var row: [String: Any] = [
                    "ended_at": ISO8601.string(endedAt),
                    "duration_minutes": log.durationMinutes ?? Int(endedAt.timeIntervalSince(log.startedAt ?? endedAt) / 60.0),
                    "notes": log.notes,
                ]
                if let location = log.location { row["location"] = location }
                if let quality = log.quality { row["quality"] = quality }
                try await patch(table: "sleep_logs", token: token, id: sleepId, row: row)
            } else {
                var row: [String: Any] = [
                    "id": (log.sleepLogId ?? log.id).uuidString,
                    "started_at": ISO8601.string(log.startedAt ?? Date()),
                    "sleep_type": log.sleepType ?? "nap",
                    "notes": log.notes,
                ]
                if let endedAt = log.endedAt {
                    row["ended_at"] = ISO8601.string(endedAt)
                    row["duration_minutes"] = log.durationMinutes ?? Int(endedAt.timeIntervalSince(log.startedAt ?? endedAt) / 60.0)
                }
                if let location = log.location { row["location"] = location }
                if let quality = log.quality { row["quality"] = quality }
                try await insert(table: "sleep_logs", token: token, familyId: familyId, babyId: babyId, row: row)
            }
        case .activity:
            if let endedAt = log.endedAt, let activityId = log.activityLogId {
                let row: [String: Any] = [
                    "ended_at": ISO8601.string(endedAt),
                    "duration_minutes": log.durationMinutes ?? Int(endedAt.timeIntervalSince(log.startedAt ?? endedAt) / 60.0),
                    "notes": log.notes,
                ]
                try await patch(table: "activity_logs", token: token, id: activityId, row: row)
            } else {
                var row: [String: Any] = [
                    "id": (log.activityLogId ?? log.id).uuidString,
                    "started_at": ISO8601.string(log.startedAt ?? Date()),
                    "activity_type": log.activityType ?? "play",
                    "notes": log.notes,
                ]
                if let endedAt = log.endedAt {
                    row["ended_at"] = ISO8601.string(endedAt)
                    row["duration_minutes"] = log.durationMinutes ?? Int(endedAt.timeIntervalSince(log.startedAt ?? endedAt) / 60.0)
                }
                try await insert(table: "activity_logs", token: token, familyId: familyId, babyId: babyId, row: row)
            }
        }
    }

    static func refreshLiveActivity(confirmation: String) async {
        guard #available(iOS 16.2, *) else { return }
        let last = TrackerRuntimeStore.lastFeed()
        let active = TrackerRuntimeStore.activeFeed()
        let sleep = TrackerRuntimeStore.activeSleep()
        let state = LiveActivityStateFactory.make(
            babyName: TrackerRuntimeStore.babyName(),
            lastFeedDate: last.date,
            lastFeedType: last.type,
            lastFeedDetail: last.detail,
            activeStart: active?.start,
            activeLabel: active?.type.label,
            confirmation: confirmation,
            activeSleepStart: sleep?.start,
            activeSleepLabel: sleep.map { $0.type == "night" ? "Night sleep" : "Nap" }
        )
        for activity in Activity<BabyFeedActivityAttributes>.activities {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    private static func storedAccessToken() -> String? {
        guard let data = UserDefaults.standard.data(forKey: TrackerRuntimeStore.sessionKey),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let token = obj["access_token"] as? String,
              !token.isEmpty else { return nil }
        return token
    }

    private static func supabaseURL() -> String {
        if let stored = UserDefaults.standard.string(forKey: TrackerRuntimeStore.supabaseURLKey), !stored.isEmpty { return stored }
        if let bundled = Bundle.main.object(forInfoDictionaryKey: "YBABSupabaseURL") as? String, bundled.hasPrefix("https://") {
            return bundled
        }
        return TrackerRuntimeStore.defaultSupabaseURL
    }

    private static func anonKey() -> String {
        if let stored = UserDefaults.standard.string(forKey: TrackerRuntimeStore.supabaseAnonKey), stored.count > 20 { return stored }
        if let bundled = Bundle.main.object(forInfoDictionaryKey: "YBABSupabaseAnonKey") as? String, bundled.count > 20 {
            return bundled
        }
        return ""
    }

    private static func insert(table: String, token: String, familyId: UUID, babyId: UUID, row: [String: Any]) async throws {
        let key = anonKey()
        guard key.count > 20 else { throw IntentLogError.notConfigured }
        var next = row
        next["family_id"] = familyId.uuidString
        next["baby_id"] = babyId.uuidString
        let body = try JSONSerialization.data(withJSONObject: next)
        let base = supabaseURL().trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + "/rest/v1/\(table)") else { throw IntentLogError.badURL }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(key, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        req.httpBody = body
        let (_, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw IntentLogError.http(code) }
    }

    private static func patch(table: String, token: String, id: UUID, row: [String: Any]) async throws {
        let key = anonKey()
        guard key.count > 20 else { throw IntentLogError.notConfigured }
        let body = try JSONSerialization.data(withJSONObject: row)
        let base = supabaseURL().trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + "/rest/v1/\(table)?id=eq.\(id.uuidString)") else { throw IntentLogError.badURL }
        var req = URLRequest(url: url)
        req.httpMethod = "PATCH"
        req.setValue(key, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        req.httpBody = body
        let (_, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw IntentLogError.http(code) }
    }
}

enum IntentLogError: Error {
    case notSignedIn
    case missingFamily
    case notConfigured
    case badURL
    case http(Int)
}
