import Foundation
import SwiftUI

@MainActor
final class AppStore: ObservableObject {
    @Published var session: AuthSession?
    @Published var isDemo = UserDefaults.standard.bool(forKey: "ybab.ios.demoMode")
    @Published var familyId: UUID?
    @Published var family: FamilyRecord?
    @Published var profile: ParentProfile?
    @Published var members: [FamilyMember] = []
    @Published var baby: BabyProfile?
    @Published var feeds: [FeedLog] = []
    @Published var diapers: [DiaperLog] = []
    @Published var pumps: [PumpLog] = []
    @Published var solids: [SolidLog] = []
    @Published var sleeps: [SleepLog] = []
    @Published var observations: [Observation] = []
    @Published var activityCompletions: [ActivityCompletion] = []
    @Published var lessonCompletions: [LessonCompletion] = []
    @Published var journal: [JournalEntry] = []
    @Published var events: [FamilyEvent] = []
    @Published var invitations: [FamilyInvitation] = []
    @Published var activePumpStart: Date?
    @Published var error: String?
    @Published var busy = false
    @Published var unit: VolumeUnit = UserDefaults.standard.string(forKey: "ybab.volumeUnit") == "oz" ? .oz : .ml
    @Published var activeFeedStart: Date?
    @Published var activeFeedType: FeedType?
    @Published var activeSleepStart: Date?
    @Published var activeSleepType: SleepType?
    @Published var activeSleepId: UUID?

    private let sessionKey = "ybab.ios.session"
    let content = ContentLibrary.shared

    init() {
        if let data = UserDefaults.standard.data(forKey: sessionKey),
           let saved = try? JSONDecoder().decode(AuthSession.self, from: data) {
            session = saved
        }
        if isDemo { apply(DemoStore.shared.snapshot) }
        restoreRuntimeState()
    }

    var lastFeed: FeedLog? { feeds.sorted { $0.startedAt > $1.startedAt }.first }
    var lastDiaper: DiaperLog? { diapers.sorted { $0.changedAt > $1.changedAt }.first }
    var lastPump: PumpLog? { pumps.sorted { $0.startedAt > $1.startedAt }.first }
    var lastSolid: SolidLog? { solids.sorted { $0.loggedAt > $1.loggedAt }.first }
    var lastSleep: SleepLog? { sleeps.sorted { $0.startedAt > $1.startedAt }.first }
    var napPrediction: NapWindowPrediction {
        SleepMath.predictNapWindow(
            dateOfBirth: baby?.dateOfBirth ?? AgeMath.isoDate(Date()),
            sleeps: sleeps,
            dueDate: baby?.dueDate,
            useCorrected: baby?.useCorrectedAge ?? false
        )
    }
    var babyName: String { baby?.nickname ?? "Baby" }
    var isSignedIn: Bool { isDemo || session != nil }
    var familyReady: Bool { familyId != nil && baby != nil }
    var age: BabyAge {
        guard let baby else { return AgeMath.calculateAge(dateOfBirth: AgeMath.isoDate(Date())) }
        return AgeMath.calculateAge(dateOfBirth: baby.dateOfBirth, dueDate: baby.dueDate, useCorrected: baby.useCorrectedAge)
    }
    var actorName: String { profile?.displayName ?? "Parent" }
    var actorId: UUID? { profile?.id ?? session?.userId }

    func setUnit(_ next: VolumeUnit) {
        unit = next
        UserDefaults.standard.set(next.rawValue, forKey: "ybab.volumeUnit")
        persistRuntimeContext()
        Task { await refreshLiveActivity() }
    }

    func persistRuntimeContext() {
        TrackerRuntimeStore.persistContext(
            familyId: familyId,
            babyId: baby?.id,
            babyName: babyName,
            userId: actorId
        )
        TrackerRuntimeStore.persistActiveFeed(start: activeFeedStart, type: activeFeedType)
        TrackerRuntimeStore.persistActiveSleep(start: activeSleepStart, type: activeSleepType?.rawValue, id: activeSleepId)
    }

    func restoreRuntimeState() {
        if let active = TrackerRuntimeStore.activeFeed() {
            activeFeedStart = active.start
            activeFeedType = active.type
        }
        if let sleep = TrackerRuntimeStore.activeSleep() {
            activeSleepStart = sleep.start
            activeSleepType = SleepType(rawValue: sleep.type) ?? .nap
            activeSleepId = sleep.id
        } else if let remote = SleepMath.activeSleep(sleeps) {
            activeSleepStart = remote.startedAt
            activeSleepType = remote.sleepType
            activeSleepId = remote.id
        }
        persistRuntimeContext()
    }

    func handleExternalLogChange() async {
        restoreRuntimeState()
        await applyPendingLogs()
        if isDemo {
            apply(DemoStore.shared.snapshot)
        } else if session != nil {
            await refresh()
        }
        persistRuntimeContext()
        await refreshLiveActivity()
    }

    func applyPendingLogs() async {
        let pending = PendingLogQueue.unsynced()
        guard !pending.isEmpty else { return }
        if isDemo {
            DemoStore.shared.apply { snap in
                for log in pending {
                    Self.insertPending(log, into: &snap)
                }
            }
            PendingLogQueue.clear()
            apply(DemoStore.shared.snapshot)
            return
        }
        for log in pending {
            do {
                try await IntentLogService.upload(log)
                PendingLogQueue.remove(id: log.id)
            } catch {
                break
            }
        }
    }

    private static func insertPending(_ log: PendingTrackerLog, into snap: inout FamilySnapshot) {
        switch log.kind {
        case .feed:
            let type = FeedType(rawValue: log.feedType ?? "") ?? .breastMilkBottle
            let started = log.startedAt ?? log.createdAt
            let feed = FeedLog(
                id: log.id,
                familyId: snap.family.id,
                babyId: snap.baby.id,
                createdBy: snap.profile.id,
                startedAt: started,
                endedAt: log.endedAt,
                durationSeconds: log.durationSeconds,
                feedType: type,
                quantityMl: log.quantityMl,
                notes: log.notes,
                createdAt: log.createdAt,
                updatedAt: log.createdAt
            )
            snap.feeds.insert(feed, at: 0)
        case .diaper:
            let diaper = DiaperLog(
                id: log.id,
                familyId: snap.family.id,
                babyId: snap.baby.id,
                createdBy: snap.profile.id,
                changedAt: log.changedAt ?? log.createdAt,
                diaperType: DiaperType(rawValue: log.diaperType ?? "") ?? .wet,
                notes: log.notes
            )
            snap.diapers.insert(diaper, at: 0)
        case .pump:
            let pump = PumpLog(
                id: log.id,
                familyId: snap.family.id,
                babyId: snap.baby.id,
                createdBy: snap.profile.id,
                startedAt: log.startedAt ?? log.createdAt,
                endedAt: log.endedAt,
                durationSeconds: log.durationSeconds,
                leftMl: log.leftMl,
                rightMl: log.rightMl,
                totalMl: log.totalMl,
                notes: log.notes
            )
            snap.pumps.insert(pump, at: 0)
        case .solid:
            let meal = SolidLog(
                id: log.id,
                familyId: snap.family.id,
                babyId: snap.baby.id,
                loggedBy: snap.profile.id,
                loggedAt: log.loggedAt ?? log.createdAt,
                foodName: log.foodName ?? "Solid meal",
                foodCategory: FoodCategory(rawValue: log.foodCategory ?? "") ?? .combo,
                preparation: SolidPreparation(rawValue: log.preparation ?? "") ?? .puree,
                portion: SolidPortion(rawValue: log.portion ?? "") ?? .taste,
                preference: SolidPreference(rawValue: log.preference ?? "") ?? .neutral,
                allergens: (log.allergens ?? []).compactMap(TopAllergen.init(rawValue:)),
                reaction: SolidReaction(rawValue: log.reaction ?? "") ?? .none,
                reactionNotes: log.reactionNotes ?? "",
                notes: log.notes,
                createdAt: log.createdAt
            )
            snap.solids.insert(meal, at: 0)
        case .sleep:
            if let ended = log.endedAt, let existingId = log.sleepLogId, let i = snap.sleeps.firstIndex(where: { $0.id == existingId }) {
                snap.sleeps[i].endedAt = ended
                snap.sleeps[i].durationMinutes = log.durationMinutes
                snap.sleeps[i].location = log.location.flatMap(SleepLocation.init(rawValue:))
                snap.sleeps[i].quality = log.quality.flatMap(SleepQuality.init(rawValue:))
                snap.sleeps[i].notes = log.notes
            } else {
                let sleep = SleepLog(
                    id: log.sleepLogId ?? log.id,
                    familyId: snap.family.id,
                    babyId: snap.baby.id,
                    loggedBy: snap.profile.id,
                    startedAt: log.startedAt ?? log.createdAt,
                    endedAt: log.endedAt,
                    durationMinutes: log.durationMinutes,
                    sleepType: SleepType(rawValue: log.sleepType ?? "") ?? .nap,
                    location: log.location.flatMap(SleepLocation.init(rawValue:)),
                    quality: log.quality.flatMap(SleepQuality.init(rawValue:)),
                    notes: log.notes,
                    createdAt: log.createdAt
                )
                snap.sleeps.insert(sleep, at: 0)
            }
        }
    }

    func persist(_ session: AuthSession?) {
        self.session = session
        if let session, let data = try? JSONEncoder().encode(session) {
            UserDefaults.standard.set(data, forKey: sessionKey)
        } else {
            UserDefaults.standard.removeObject(forKey: sessionKey)
        }
    }

    func enterDemo() {
        isDemo = true
        UserDefaults.standard.set(true, forKey: "ybab.ios.demoMode")
        persist(nil)
        apply(DemoStore.shared.snapshot)
        Task { await refreshLiveActivity() }
    }

    func exitDemo() {
        isDemo = false
        UserDefaults.standard.set(false, forKey: "ybab.ios.demoMode")
        clearFamily()
    }

    func signIn(email: String, password: String) async {
        await run {
            self.exitDemo()
            let s = try await SupabaseAPI.shared.signIn(email: email, password: password)
            persist(s)
            try await loadFamily()
        }
    }

    func signUp(email: String, password: String) async -> Bool {
        var needsConfirm = false
        await run {
            self.exitDemo()
            if let s = try await SupabaseAPI.shared.signUp(email: email, password: password) {
                persist(s)
                try await loadFamily()
            } else {
                needsConfirm = true
            }
        }
        return needsConfirm
    }

    func signOut() {
        persist(nil)
        isDemo = false
        UserDefaults.standard.set(false, forKey: "ybab.ios.demoMode")
        clearFamily()
        Task { await LiveActivityManager.shared.endAll() }
    }

    func bootstrap() async {
        await applyPendingLogs()
        if isDemo {
            apply(DemoStore.shared.snapshot)
            persistRuntimeContext()
            await refreshLiveActivity()
            return
        }
        guard var s = session else { return }
        do {
            s = try await SupabaseAPI.shared.refresh(s)
            persist(s)
            try await loadFamily()
        } catch {
            persist(nil)
        }
    }

    func refresh() async {
        if isDemo {
            apply(DemoStore.shared.snapshot)
            return
        }
        await run { try await loadFamily() }
    }

    func createFamily(displayName: String, role: String, familyName: String, babyNickname: String, dob: String, dueDate: String?, useCorrectedAge: Bool) async {
        await run {
            guard let token = session?.accessToken else { throw APIError.message("Sign in first") }
            var payload: [String: Any] = [
                "p_display_name": displayName, "p_role": role, "p_family_name": familyName,
                "p_baby_nickname": babyNickname, "p_date_of_birth": dob, "p_use_corrected_age": useCorrectedAge,
            ]
            if let dueDate { payload["p_due_date"] = dueDate }
            _ = try await SupabaseAPI.shared.rpc("create_family_with_baby", token: token, payload: payload)
            try await loadFamily()
        }
    }

    func acceptInvite(token: String, displayName: String, role: String) async {
        await run {
            guard let access = session?.accessToken else { throw APIError.message("Sign in first") }
            _ = try await SupabaseAPI.shared.rpc("accept_family_invitation", token: access, payload: [
                "p_token": token, "p_display_name": displayName, "p_role": role,
            ])
            try await loadFamily()
        }
    }

    func createInvite(email: String? = nil) async -> String? {
        if isDemo { return "DEMO-INVITE-TOKEN" }
        var tokenOut: String?
        await run {
            guard let access = session?.accessToken, let familyId else { throw APIError.message("No family") }
            var payload: [String: Any] = ["p_family_id": familyId.uuidString, "p_valid_hours": 72]
            if let email, !email.isEmpty { payload["p_email"] = email }
            let data = try await SupabaseAPI.shared.rpc("create_family_invitation", token: access, payload: payload)
            if let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]], let token = rows.first?["token"] as? String {
                tokenOut = token
            } else if let row = try JSONSerialization.jsonObject(with: data) as? [String: Any], let token = row["token"] as? String {
                tokenOut = token
            }
            try await loadFamily()
        }
        return tokenOut
    }

    func revokeInvite(_ id: UUID) async {
        if isDemo { return }
        await run {
            guard let access = session?.accessToken else { throw APIError.message("Sign in first") }
            _ = try await SupabaseAPI.shared.rpc("revoke_family_invitation", token: access, payload: ["p_invitation_id": id.uuidString])
            try await loadFamily()
        }
    }

    func updateBaby(nickname: String, dateOfBirth: String, dueDate: String?, useCorrectedAge: Bool) async {
        if isDemo {
            DemoStore.shared.apply { snap in
                snap.baby.nickname = nickname
                snap.baby.dateOfBirth = dateOfBirth
                snap.baby.dueDate = dueDate
                snap.baby.useCorrectedAge = useCorrectedAge
                self.pushEvent(&snap, kind: "baby_updated", summary: "\(snap.profile.displayName) updated the baby profile")
            }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let baby else { throw APIError.message("Family not loaded") }
            var patch: [String: Any] = [
                "nickname": nickname, "date_of_birth": dateOfBirth, "use_corrected_age": useCorrectedAge,
            ]
            patch["due_date"] = dueDate as Any? ?? NSNull()
            try await SupabaseAPI.shared.updateBaby(token: token, id: baby.id, patch: patch)
            try await loadFamily()
        }
    }

    func updateProfile(displayName: String, role: String) async {
        if isDemo {
            DemoStore.shared.apply { snap in
                snap.profile.displayName = displayName
                snap.profile.role = role
                if let i = snap.members.firstIndex(where: { $0.userId == snap.profile.id }) {
                    snap.members[i].displayName = displayName
                    snap.members[i].role = role
                }
            }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let userId = session?.userId else { throw APIError.message("Sign in first") }
            try await SupabaseAPI.shared.updateProfile(token: token, userId: userId, displayName: displayName, role: role)
            try await loadFamily()
        }
    }

    func startNursing(_ type: FeedType) {
        activeFeedType = type
        activeFeedStart = Date()
        persistRuntimeContext()
        Task { await refreshLiveActivity() }
    }

    func saveActiveNursing() async {
        guard let start = activeFeedStart, let type = activeFeedType else { return }
        await saveFeed(type: type, startedAt: start, endedAt: Date(), quantityMl: nil, notes: "")
        activeFeedStart = nil
        activeFeedType = nil
        persistRuntimeContext()
    }

    func saveFeed(type: FeedType, startedAt: Date, endedAt: Date?, quantityMl: Double?, notes: String, id: UUID? = nil) async {
        if isDemo {
            DemoStore.shared.apply { snap in
                let log = FeedLog(id: id ?? UUID(), familyId: snap.family.id, babyId: snap.baby.id, createdBy: snap.profile.id, startedAt: startedAt, endedAt: endedAt, durationSeconds: endedAt.map { Int($0.timeIntervalSince(startedAt)) }, feedType: type, quantityMl: quantityMl, notes: notes, createdAt: Date(), updatedAt: Date())
                if let id, let i = snap.feeds.firstIndex(where: { $0.id == id }) { snap.feeds[i] = log }
                else { snap.feeds.insert(log, at: 0) }
                self.pushEvent(&snap, kind: "feed_logged", summary: "\(snap.profile.displayName) logged a feed")
            }
            apply(DemoStore.shared.snapshot)
            await refreshLiveActivity()
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            var row: [String: Any] = ["started_at": ISO8601.string(startedAt), "feed_type": type.rawValue, "notes": notes]
            if let endedAt {
                row["ended_at"] = ISO8601.string(endedAt)
                row["duration_seconds"] = Int(endedAt.timeIntervalSince(startedAt))
            }
            if let quantityMl { row["quantity_ml"] = quantityMl }
            if let id { try await SupabaseAPI.shared.updateFeed(token: token, id: id, feed: row) }
            else { try await SupabaseAPI.shared.insertFeed(token: token, familyId: familyId, babyId: baby.id, feed: row) }
            try await loadFamily()
        }
    }

    func deleteFeed(_ id: UUID) async {
        if isDemo {
            DemoStore.shared.apply { $0.feeds.removeAll { $0.id == id } }
            apply(DemoStore.shared.snapshot)
            await refreshLiveActivity()
            return
        }
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deleteFeed(token: token, id: id)
            try await loadFamily()
        }
    }

    func saveDiaper(type: DiaperType, changedAt: Date, notes: String, id: UUID? = nil) async {
        if isDemo {
            DemoStore.shared.apply { snap in
                let log = DiaperLog(id: id ?? UUID(), familyId: snap.family.id, babyId: snap.baby.id, createdBy: snap.profile.id, changedAt: changedAt, diaperType: type, notes: notes)
                if let id, let i = snap.diapers.firstIndex(where: { $0.id == id }) { snap.diapers[i] = log }
                else { snap.diapers.insert(log, at: 0) }
                self.pushEvent(&snap, kind: "diaper_logged", summary: "\(snap.profile.displayName) logged a diaper")
            }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            let row: [String: Any] = ["changed_at": ISO8601.string(changedAt), "diaper_type": type.rawValue, "notes": notes]
            if let id { try await SupabaseAPI.shared.updateDiaper(token: token, id: id, diaper: row) }
            else { try await SupabaseAPI.shared.insertDiaper(token: token, familyId: familyId, babyId: baby.id, diaper: row) }
            try await loadFamily()
        }
    }

    func deleteDiaper(_ id: UUID) async {
        if isDemo {
            DemoStore.shared.apply { $0.diapers.removeAll { $0.id == id } }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deleteDiaper(token: token, id: id)
            try await loadFamily()
        }
    }

    func startPump() { activePumpStart = Date() }

    func savePump(startedAt: Date, endedAt: Date?, leftMl: Double?, rightMl: Double?, totalMl: Double?, notes: String, id: UUID? = nil) async {
        if isDemo {
            DemoStore.shared.apply { snap in
                let total = totalMl ?? ((leftMl ?? 0) + (rightMl ?? 0))
                let log = PumpLog(id: id ?? UUID(), familyId: snap.family.id, babyId: snap.baby.id, createdBy: snap.profile.id, startedAt: startedAt, endedAt: endedAt, durationSeconds: endedAt.map { Int($0.timeIntervalSince(startedAt)) }, leftMl: leftMl, rightMl: rightMl, totalMl: total, notes: notes)
                if let id, let i = snap.pumps.firstIndex(where: { $0.id == id }) { snap.pumps[i] = log }
                else { snap.pumps.insert(log, at: 0) }
                self.pushEvent(&snap, kind: "pump_logged", summary: "\(snap.profile.displayName) logged a pump session")
            }
            activePumpStart = nil
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            var row: [String: Any] = ["started_at": ISO8601.string(startedAt), "notes": notes]
            if let endedAt {
                row["ended_at"] = ISO8601.string(endedAt)
                row["duration_seconds"] = Int(endedAt.timeIntervalSince(startedAt))
            }
            if let leftMl { row["left_ml"] = leftMl }
            if let rightMl { row["right_ml"] = rightMl }
            if let totalMl { row["total_ml"] = totalMl }
            else if leftMl != nil || rightMl != nil { row["total_ml"] = (leftMl ?? 0) + (rightMl ?? 0) }
            if let id { try await SupabaseAPI.shared.updatePump(token: token, id: id, pump: row) }
            else { try await SupabaseAPI.shared.insertPump(token: token, familyId: familyId, babyId: baby.id, pump: row) }
            activePumpStart = nil
            try await loadFamily()
        }
    }

    func deletePump(_ id: UUID) async {
        if isDemo {
            DemoStore.shared.apply { $0.pumps.removeAll { $0.id == id } }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deletePump(token: token, id: id)
            try await loadFamily()
        }
    }

    func saveSolid(
        foodName: String,
        category: FoodCategory,
        preparation: SolidPreparation,
        portion: SolidPortion,
        preference: SolidPreference,
        allergens: [TopAllergen],
        reaction: SolidReaction,
        reactionNotes: String,
        notes: String,
        loggedAt: Date,
        id: UUID? = nil
    ) async {
        if isDemo {
            DemoStore.shared.apply { snap in
                let log = SolidLog(
                    id: id ?? UUID(), familyId: snap.family.id, babyId: snap.baby.id, loggedBy: snap.profile.id,
                    loggedAt: loggedAt, foodName: foodName, foodCategory: category, preparation: preparation,
                    portion: portion, preference: preference, allergens: allergens, reaction: reaction,
                    reactionNotes: reactionNotes, notes: notes, createdAt: Date()
                )
                if let id, let i = snap.solids.firstIndex(where: { $0.id == id }) { snap.solids[i] = log }
                else { snap.solids.insert(log, at: 0) }
                self.pushEvent(&snap, kind: "solid_logged", summary: "\(snap.profile.displayName) logged a solid meal: \(foodName)")
            }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            let row: [String: Any] = [
                "logged_at": ISO8601.string(loggedAt),
                "food_name": foodName,
                "food_category": category.rawValue,
                "preparation": preparation.rawValue,
                "portion": portion.rawValue,
                "preference": preference.rawValue,
                "allergens": allergens.map(\.rawValue),
                "reaction": reaction.rawValue,
                "reaction_notes": reactionNotes,
                "notes": notes,
            ]
            if let id { try await SupabaseAPI.shared.updateSolid(token: token, id: id, solid: row) }
            else { try await SupabaseAPI.shared.insertSolid(token: token, familyId: familyId, babyId: baby.id, solid: row) }
            try await loadFamily()
        }
    }

    func deleteSolid(_ id: UUID) async {
        if isDemo {
            DemoStore.shared.apply { $0.solids.removeAll { $0.id == id } }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deleteSolid(token: token, id: id)
            try await loadFamily()
        }
    }

    func startSleep(_ type: SleepType) async {
        if activeSleepStart != nil { return }
        let start = Date()
        activeSleepStart = start
        activeSleepType = type
        persistRuntimeContext()
        if isDemo {
            let id = UUID()
            DemoStore.shared.apply { snap in
                let log = SleepLog(
                    id: id, familyId: snap.family.id, babyId: snap.baby.id, loggedBy: snap.profile.id,
                    startedAt: start, endedAt: nil, durationMinutes: nil, sleepType: type,
                    location: nil, quality: nil, notes: "", createdAt: start
                )
                snap.sleeps.insert(log, at: 0)
                self.pushEvent(&snap, kind: "sleep_logged", summary: "\(snap.profile.displayName) started \(type == .night ? "night sleep" : "a nap")")
            }
            activeSleepId = id
            apply(DemoStore.shared.snapshot)
            persistRuntimeContext()
            await refreshLiveActivity()
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            let row: [String: Any] = [
                "started_at": ISO8601.string(start),
                "sleep_type": type.rawValue,
                "notes": "",
            ]
            activeSleepId = try await SupabaseAPI.shared.insertSleep(token: token, familyId: familyId, babyId: baby.id, sleep: row)
            persistRuntimeContext()
            try await loadFamily()
        }
        await refreshLiveActivity()
    }

    func endSleep(location: SleepLocation?, quality: SleepQuality?, notes: String) async {
        guard let start = activeSleepStart else { return }
        let ended = Date()
        let minutes = max(0, Int(ended.timeIntervalSince(start) / 60.0))
        if isDemo {
            DemoStore.shared.apply { snap in
                if let id = self.activeSleepId, let i = snap.sleeps.firstIndex(where: { $0.id == id }) {
                    snap.sleeps[i].endedAt = ended
                    snap.sleeps[i].durationMinutes = minutes
                    snap.sleeps[i].location = location
                    snap.sleeps[i].quality = quality
                    snap.sleeps[i].notes = notes
                } else {
                    let log = SleepLog(
                        id: UUID(), familyId: snap.family.id, babyId: snap.baby.id, loggedBy: snap.profile.id,
                        startedAt: start, endedAt: ended, durationMinutes: minutes,
                        sleepType: self.activeSleepType ?? .nap, location: location, quality: quality, notes: notes, createdAt: start
                    )
                    snap.sleeps.insert(log, at: 0)
                }
                self.pushEvent(&snap, kind: "sleep_logged", summary: "\(snap.profile.displayName) ended \(self.activeSleepType == .night ? "night sleep" : "a nap")")
            }
            activeSleepStart = nil
            activeSleepType = nil
            activeSleepId = nil
            apply(DemoStore.shared.snapshot)
            persistRuntimeContext()
            await refreshLiveActivity()
            return
        }
        await run {
            guard let token = session?.accessToken else { throw APIError.message("Sign in first") }
            var row: [String: Any] = [
                "ended_at": ISO8601.string(ended),
                "duration_minutes": minutes,
                "notes": notes,
            ]
            if let location { row["location"] = location.rawValue }
            if let quality { row["quality"] = quality.rawValue }
            if let id = activeSleepId {
                try await SupabaseAPI.shared.updateSleep(token: token, id: id, sleep: row)
            } else if let familyId, let baby {
                row["started_at"] = ISO8601.string(start)
                row["sleep_type"] = (activeSleepType ?? .nap).rawValue
                _ = try await SupabaseAPI.shared.insertSleep(token: token, familyId: familyId, babyId: baby.id, sleep: row)
            }
            activeSleepStart = nil
            activeSleepType = nil
            activeSleepId = nil
            persistRuntimeContext()
            try await loadFamily()
        }
        await refreshLiveActivity()
    }

    func saveSleep(
        startedAt: Date,
        endedAt: Date,
        type: SleepType,
        location: SleepLocation?,
        quality: SleepQuality?,
        notes: String,
        id: UUID? = nil
    ) async {
        let minutes = max(0, Int(endedAt.timeIntervalSince(startedAt) / 60.0))
        if isDemo {
            DemoStore.shared.apply { snap in
                let log = SleepLog(
                    id: id ?? UUID(), familyId: snap.family.id, babyId: snap.baby.id, loggedBy: snap.profile.id,
                    startedAt: startedAt, endedAt: endedAt, durationMinutes: minutes, sleepType: type,
                    location: location, quality: quality, notes: notes, createdAt: Date()
                )
                if let id, let i = snap.sleeps.firstIndex(where: { $0.id == id }) { snap.sleeps[i] = log }
                else { snap.sleeps.insert(log, at: 0) }
                self.pushEvent(&snap, kind: "sleep_logged", summary: "\(snap.profile.displayName) logged \(type == .night ? "night sleep" : "a nap")")
            }
            apply(DemoStore.shared.snapshot)
            await refreshLiveActivity()
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            var row: [String: Any] = [
                "started_at": ISO8601.string(startedAt),
                "ended_at": ISO8601.string(endedAt),
                "duration_minutes": minutes,
                "sleep_type": type.rawValue,
                "notes": notes,
            ]
            if let location { row["location"] = location.rawValue }
            if let quality { row["quality"] = quality.rawValue }
            if let id { try await SupabaseAPI.shared.updateSleep(token: token, id: id, sleep: row) }
            else { _ = try await SupabaseAPI.shared.insertSleep(token: token, familyId: familyId, babyId: baby.id, sleep: row) }
            try await loadFamily()
        }
    }

    func deleteSleep(_ id: UUID) async {
        if isDemo {
            DemoStore.shared.apply { $0.sleeps.removeAll { $0.id == id } }
            apply(DemoStore.shared.snapshot)
            if activeSleepId == id {
                activeSleepStart = nil
                activeSleepType = nil
                activeSleepId = nil
                persistRuntimeContext()
            }
            await refreshLiveActivity()
            return
        }
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deleteSleep(token: token, id: id)
            if activeSleepId == id {
                activeSleepStart = nil
                activeSleepType = nil
                activeSleepId = nil
                persistRuntimeContext()
            }
            try await loadFamily()
        }
    }

    func setObservation(skillId: String, status: ObservationStatus, notes: String, observedOn: String?) async {
        if isDemo {
            DemoStore.shared.apply { snap in
                let obs = Observation(id: snap.observations.first(where: { $0.skillId == skillId })?.id ?? UUID(), babyId: snap.baby.id, skillId: skillId, status: status, observedOn: observedOn, notes: notes, recordedBy: snap.profile.id, recordedByName: snap.profile.displayName, updatedAt: Date())
                if let i = snap.observations.firstIndex(where: { $0.skillId == skillId }) { snap.observations[i] = obs }
                else { snap.observations.append(obs) }
                self.pushEvent(&snap, kind: "observation_recorded", summary: "\(snap.profile.displayName) recorded \(skillId)")
            }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            try await SupabaseAPI.shared.upsertObservation(token: token, familyId: familyId, babyId: baby.id, skillId: skillId, status: status.rawValue, notes: notes, observedOn: observedOn)
            try await loadFamily()
        }
    }

    func setActivityDone(activityId: String, date: String, done: Bool, feedback: String = "") async {
        if isDemo {
            DemoStore.shared.apply { snap in
                snap.activityCompletions.removeAll { $0.activityId == activityId && $0.completedOn == date }
                if done {
                    snap.activityCompletions.insert(ActivityCompletion(id: UUID(), babyId: snap.baby.id, activityId: activityId, completedOn: date, feedback: feedback, completedBy: snap.profile.id, completedByName: snap.profile.displayName), at: 0)
                    let title = ContentLibrary.shared.activity(activityId)?.title ?? activityId
                    self.pushEvent(&snap, kind: "activity_completed", summary: "\(snap.profile.displayName) completed \(title)")
                }
            }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            try await SupabaseAPI.shared.setActivityDone(token: token, familyId: familyId, babyId: baby.id, activityId: activityId, date: date, done: done, feedback: feedback)
            try await loadFamily()
        }
    }

    func setLessonDone(lessonId: String, done: Bool) async {
        if isDemo {
            DemoStore.shared.apply { snap in
                snap.lessonCompletions.removeAll { $0.lessonId == lessonId }
                if done {
                    snap.lessonCompletions.append(LessonCompletion(id: UUID(), babyId: snap.baby.id, lessonId: lessonId, completedBy: snap.profile.id, completedByName: snap.profile.displayName, completedAt: Date()))
                    let title = ContentLibrary.shared.lesson(lessonId)?.title ?? lessonId
                    self.pushEvent(&snap, kind: "lesson_completed", summary: "\(snap.profile.displayName) completed the lesson “\(title)”")
                }
            }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            try await SupabaseAPI.shared.setLessonDone(token: token, familyId: familyId, babyId: baby.id, lessonId: lessonId, done: done)
            try await loadFamily()
        }
    }

    func saveJournal(id: UUID?, category: JournalCategory, title: String, description: String, entryDate: String, photoJPEG: Data?) async {
        let ageDays = baby.map { AgeMath.calculateAge(dateOfBirth: $0.dateOfBirth, today: AgeMath.parseDate(entryDate)).days } ?? 0
        if isDemo {
            DemoStore.shared.apply { snap in
                let entry = JournalEntry(id: id ?? UUID(), babyId: snap.baby.id, category: category, title: title, description: description, entryDate: entryDate, babyAgeDays: ageDays, authorId: snap.profile.id, authorName: snap.profile.displayName, photoPath: photoJPEG == nil ? snap.journal.first(where: { $0.id == id })?.photoPath : "demo-photo", createdAt: Date(), updatedAt: Date())
                if let id, let i = snap.journal.firstIndex(where: { $0.id == id }) { snap.journal[i] = entry }
                else {
                    snap.journal.insert(entry, at: 0)
                    self.pushEvent(&snap, kind: "memory_added", summary: "\(snap.profile.displayName) added a memory: \(title)")
                }
            }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            let entryId = try await SupabaseAPI.shared.saveJournal(token: token, familyId: familyId, babyId: baby.id, id: id, category: category.rawValue, title: title, description: description, entryDate: entryDate, ageDays: ageDays)
            if let photoJPEG {
                try await SupabaseAPI.shared.uploadJournalPhoto(token: token, familyId: familyId, entryId: entryId, jpeg: photoJPEG)
            }
            try await loadFamily()
        }
    }

    func deleteJournal(_ id: UUID) async {
        if isDemo {
            DemoStore.shared.apply { $0.journal.removeAll { $0.id == id } }
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deleteJournal(token: token, id: id)
            try await loadFamily()
        }
    }

    func photoURL(path: String) async -> URL? {
        guard !isDemo, let token = session?.accessToken else { return nil }
        return try? await SupabaseAPI.shared.signedPhotoURL(token: token, path: path)
    }

    func submitFeedback(feature: String, rating: Int, feedback: String, bug: String) async {
        if isDemo { return }
        await run {
            guard let token = session?.accessToken, let userId = session?.userId else { throw APIError.message("Sign in first") }
            try await SupabaseAPI.shared.submitFeedback(token: token, userId: userId, feature: feature, rating: rating, feedback: feedback, bug: bug)
        }
    }

    func deleteFamilyData() async {
        if isDemo {
            DemoStore.shared.reset()
            apply(DemoStore.shared.snapshot)
            return
        }
        await run {
            guard let token = session?.accessToken else { throw APIError.message("Sign in first") }
            _ = try await SupabaseAPI.shared.rpc("delete_my_family_data", token: token, payload: [:])
            clearFamily()
        }
    }

    func switchDemoParent(_ mom: Bool) {
        guard isDemo else { return }
        DemoStore.shared.apply { snap in
            let id = mom ? DemoIDs.mom : DemoIDs.dad
            if let m = snap.members.first(where: { $0.userId == id }) {
                snap.profile = ParentProfile(id: m.userId, displayName: m.displayName, role: m.role)
            }
        }
        apply(DemoStore.shared.snapshot)
    }

    private func apply(_ snap: FamilySnapshot) {
        familyId = snap.family.id
        family = snap.family
        profile = snap.profile
        members = snap.members
        baby = snap.baby
        feeds = snap.feeds
        diapers = snap.diapers
        pumps = snap.pumps
        solids = snap.solids
        sleeps = snap.sleeps
        if let remote = SleepMath.activeSleep(snap.sleeps) {
            activeSleepStart = remote.startedAt
            activeSleepType = remote.sleepType
            activeSleepId = remote.id
        } else if isDemo {
            activeSleepStart = nil
            activeSleepType = nil
            activeSleepId = nil
        }
        observations = snap.observations
        activityCompletions = snap.activityCompletions
        lessonCompletions = snap.lessonCompletions
        journal = snap.journal
        events = snap.events
        invitations = snap.invitations
        persistRuntimeContext()
    }

    private func clearFamily() {
        familyId = nil
        family = nil
        profile = nil
        members = []
        baby = nil
        feeds = []
        diapers = []
        pumps = []
        solids = []
        sleeps = []
        observations = []
        activityCompletions = []
        lessonCompletions = []
        journal = []
        events = []
        invitations = []
        activePumpStart = nil
        activeFeedStart = nil
        activeFeedType = nil
        activeSleepStart = nil
        activeSleepType = nil
        activeSleepId = nil
        TrackerRuntimeStore.persistContext(familyId: nil, babyId: nil, babyName: "Baby", userId: nil)
        TrackerRuntimeStore.persistActiveFeed(start: nil, type: nil)
        TrackerRuntimeStore.persistActiveSleep(start: nil, type: nil, id: nil)
    }

    private func pushEvent(_ snap: inout FamilySnapshot, kind: String, summary: String) {
        snap.events.insert(FamilyEvent(id: UUID(), familyId: snap.family.id, actorId: snap.profile.id, actorName: snap.profile.displayName, kind: kind, summary: summary, createdAt: Date()), at: 0)
    }

    private func loadFamily() async throws {
        guard var s = session else { return }
        do {
            try await loadFamilyOnce(token: s.accessToken, userId: s.userId)
        } catch {
            s = try await SupabaseAPI.shared.refresh(s)
            persist(s)
            try await loadFamilyOnce(token: s.accessToken, userId: s.userId)
        }
        await refreshLiveActivity()
    }

    private func loadFamilyOnce(token: String, userId: UUID) async throws {
        familyId = try await SupabaseAPI.shared.membership(token: token, userId: userId)
        guard let familyId else {
            clearFamily()
            return
        }
        async let familyTask = SupabaseAPI.shared.family(token: token, familyId: familyId)
        async let membersTask = SupabaseAPI.shared.members(token: token, familyId: familyId)
        async let babyTask = SupabaseAPI.shared.baby(token: token, familyId: familyId)
        async let feedsTask = SupabaseAPI.shared.feeds(token: token, familyId: familyId)
        async let diapersTask = SupabaseAPI.shared.diapers(token: token, familyId: familyId)
        async let pumpsTask = SupabaseAPI.shared.pumps(token: token, familyId: familyId)
        async let solidsTask = SupabaseAPI.shared.solids(token: token, familyId: familyId)
        async let sleepsTask = SupabaseAPI.shared.sleeps(token: token, familyId: familyId)
        async let obsTask = SupabaseAPI.shared.observations(token: token, familyId: familyId)
        async let actsTask = SupabaseAPI.shared.activityCompletions(token: token, familyId: familyId)
        async let lessonsTask = SupabaseAPI.shared.lessonCompletions(token: token, familyId: familyId)
        async let journalTask = SupabaseAPI.shared.journal(token: token, familyId: familyId)
        async let eventsTask = SupabaseAPI.shared.events(token: token, familyId: familyId)
        async let invitesTask = SupabaseAPI.shared.invitations(token: token, familyId: familyId)

        family = try await familyTask
        members = try await membersTask
        baby = try await babyTask
        feeds = try await feedsTask
        diapers = try await diapersTask
        pumps = try await pumpsTask
        solids = try await solidsTask
        sleeps = try await sleepsTask
        if let remote = SleepMath.activeSleep(sleeps) {
            activeSleepStart = remote.startedAt
            activeSleepType = remote.sleepType
            activeSleepId = remote.id
        } else {
            activeSleepStart = nil
            activeSleepType = nil
            activeSleepId = nil
        }
        var obs = try await obsTask
        var acts = try await actsTask
        var lessons = try await lessonsTask
        var notes = try await journalTask
        var feedEvents = try await eventsTask
        invitations = try await invitesTask

        let names = Dictionary(uniqueKeysWithValues: members.map { ($0.userId, $0.displayName) })
        for i in obs.indices { obs[i].recordedByName = names[obs[i].recordedBy ?? UUID()] ?? "A parent" }
        for i in acts.indices { acts[i].completedByName = names[acts[i].completedBy ?? UUID()] ?? "A parent" }
        for i in lessons.indices { lessons[i].completedByName = names[lessons[i].completedBy ?? UUID()] ?? "A parent" }
        for i in notes.indices { notes[i].authorName = names[notes[i].authorId ?? UUID()] ?? "A parent" }
        for i in feedEvents.indices { feedEvents[i].actorName = names[feedEvents[i].actorId ?? UUID()] ?? "A parent" }
        observations = obs
        activityCompletions = acts
        lessonCompletions = lessons
        journal = notes
        events = feedEvents
        if let me = members.first(where: { $0.userId == userId }) {
            profile = ParentProfile(id: me.userId, displayName: me.displayName, role: me.role)
        }
        persistRuntimeContext()
    }

    func refreshLiveActivity() async {
        persistRuntimeContext()
        await LiveActivityManager.shared.sync(
            babyName: babyName,
            lastFeed: lastFeed,
            unit: unit,
            activeStart: activeFeedStart,
            activeLabel: activeFeedType?.label,
            activeSleepStart: activeSleepStart,
            activeSleepLabel: activeSleepType?.label
        )
    }

    private func run(_ work: () async throws -> Void) async {
        busy = true
        error = nil
        do { try await work() } catch { self.error = error.localizedDescription }
        busy = false
    }
}
