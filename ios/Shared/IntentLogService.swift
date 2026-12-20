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
        }
    }

    static func refreshLiveActivity(confirmation: String) async {
        guard #available(iOS 16.2, *) else { return }
        let last = TrackerRuntimeStore.lastFeed()
        let active = TrackerRuntimeStore.activeFeed()
        let state = LiveActivityStateFactory.make(
            babyName: TrackerRuntimeStore.babyName(),
            lastFeedDate: last.date,
            lastFeedType: last.type,
            lastFeedDetail: last.detail,
            activeStart: active?.start,
            activeLabel: active?.type.label,
            confirmation: confirmation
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
}

enum IntentLogError: Error {
    case notSignedIn
    case missingFamily
    case notConfigured
    case badURL
    case http(Int)
}
