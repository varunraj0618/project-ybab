import Foundation
import SwiftUI

@MainActor
final class AppStore: ObservableObject {
    @Published var session: AuthSession?
    @Published var familyId: UUID?
    @Published var baby: BabyProfile?
    @Published var feeds: [FeedLog] = []
    @Published var diapers: [DiaperLog] = []
    @Published var pumps: [PumpLog] = []
    @Published var activePumpStart: Date?
    @Published var error: String?
    @Published var busy = false
    @Published var unit: VolumeUnit = UserDefaults.standard.string(forKey: "ybab.volumeUnit") == "oz" ? .oz : .ml
    @Published var activeFeedStart: Date?
    @Published var activeFeedType: FeedType?

    private let sessionKey = "ybab.ios.session"

    init() {
        if let data = UserDefaults.standard.data(forKey: sessionKey),
           let saved = try? JSONDecoder().decode(AuthSession.self, from: data) {
            session = saved
        }
    }

    var lastFeed: FeedLog? { feeds.sorted { $0.startedAt > $1.startedAt }.first }
    var lastDiaper: DiaperLog? { diapers.sorted { $0.changedAt > $1.changedAt }.first }
    var lastPump: PumpLog? { pumps.sorted { $0.startedAt > $1.startedAt }.first }
    var babyName: String { baby?.nickname ?? "Baby" }

    func setUnit(_ next: VolumeUnit) {
        unit = next
        UserDefaults.standard.set(next.rawValue, forKey: "ybab.volumeUnit")
        Task { await refreshLiveActivity() }
    }

    func persist(_ session: AuthSession?) {
        self.session = session
        if let session, let data = try? JSONEncoder().encode(session) {
            UserDefaults.standard.set(data, forKey: sessionKey)
        } else {
            UserDefaults.standard.removeObject(forKey: sessionKey)
        }
    }

    func signIn(email: String, password: String) async {
        await run {
            let s = try await SupabaseAPI.shared.signIn(email: email, password: password)
            persist(s)
            try await loadFamily()
        }
    }

    func signUp(email: String, password: String) async -> Bool {
        var needsConfirm = false
        await run {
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
        familyId = nil
        baby = nil
        feeds = []
        diapers = []
        pumps = []
        activePumpStart = nil
        Task { await LiveActivityManager.shared.endAll() }
    }

    func bootstrap() async {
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
        await run { try await loadFamily() }
    }

    func createFamily(displayName: String, role: String, familyName: String, babyNickname: String, dob: String) async {
        await run {
            guard let token = session?.accessToken else { throw APIError.message("Sign in first") }
            _ = try await SupabaseAPI.shared.rpc("create_family_with_baby", token: token, payload: [
                "p_display_name": displayName, "p_role": role, "p_family_name": familyName,
                "p_baby_nickname": babyNickname, "p_date_of_birth": dob, "p_use_corrected_age": false,
            ])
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

    func createInvite() async -> String? {
        var link: String?
        await run {
            guard let access = session?.accessToken, let familyId else { throw APIError.message("No family") }
            let data = try await SupabaseAPI.shared.rpc("create_family_invitation", token: access, payload: [
                "p_family_id": familyId.uuidString, "p_valid_hours": 72,
            ])
            if let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]], let token = rows.first?["token"] as? String {
                link = "\(SupabaseConfig.siteURL)#/join?token=\(token)"
            } else if let row = try JSONSerialization.jsonObject(with: data) as? [String: Any], let token = row["token"] as? String {
                link = "\(SupabaseConfig.siteURL)#/join?token=\(token)"
            }
        }
        return link
    }

    func startNursing(_ type: FeedType) {
        activeFeedType = type
        activeFeedStart = Date()
        Task { await refreshLiveActivity() }
    }

    func saveActiveNursing() async {
        guard let start = activeFeedStart, let type = activeFeedType else { return }
        let end = Date()
        await saveFeed(type: type, startedAt: start, endedAt: end, quantityMl: nil, notes: "")
        activeFeedStart = nil
        activeFeedType = nil
    }

    func saveFeed(type: FeedType, startedAt: Date, endedAt: Date?, quantityMl: Double?, notes: String, id: UUID? = nil) async {
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            var row: [String: Any] = [
                "started_at": ISO8601.string(startedAt),
                "feed_type": type.rawValue,
                "notes": notes,
            ]
            if let endedAt {
                row["ended_at"] = ISO8601.string(endedAt)
                row["duration_seconds"] = Int(endedAt.timeIntervalSince(startedAt))
            }
            if let quantityMl { row["quantity_ml"] = quantityMl }
            if let id {
                try await SupabaseAPI.shared.updateFeed(token: token, id: id, feed: row)
            } else {
                try await SupabaseAPI.shared.insertFeed(token: token, familyId: familyId, babyId: baby.id, feed: row)
            }
            try await loadFamily()
        }
    }

    func deleteFeed(_ id: UUID) async {
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deleteFeed(token: token, id: id)
            try await loadFamily()
        }
    }

    func saveDiaper(type: DiaperType, changedAt: Date, notes: String, id: UUID? = nil) async {
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            let row: [String: Any] = [
                "changed_at": ISO8601.string(changedAt),
                "diaper_type": type.rawValue,
                "notes": notes,
            ]
            if let id {
                try await SupabaseAPI.shared.updateDiaper(token: token, id: id, diaper: row)
            } else {
                try await SupabaseAPI.shared.insertDiaper(token: token, familyId: familyId, babyId: baby.id, diaper: row)
            }
            try await loadFamily()
        }
    }

    func deleteDiaper(_ id: UUID) async {
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deleteDiaper(token: token, id: id)
            try await loadFamily()
        }
    }

    func startPump() {
        activePumpStart = Date()
    }

    func savePump(startedAt: Date, endedAt: Date?, leftMl: Double?, rightMl: Double?, totalMl: Double?, notes: String, id: UUID? = nil) async {
        await run {
            guard let token = session?.accessToken, let familyId, let baby else { throw APIError.message("Family not loaded") }
            var row: [String: Any] = [
                "started_at": ISO8601.string(startedAt),
                "notes": notes,
            ]
            if let endedAt {
                row["ended_at"] = ISO8601.string(endedAt)
                row["duration_seconds"] = Int(endedAt.timeIntervalSince(startedAt))
            }
            if let leftMl { row["left_ml"] = leftMl }
            if let rightMl { row["right_ml"] = rightMl }
            if let totalMl {
                row["total_ml"] = totalMl
            } else if leftMl != nil || rightMl != nil {
                row["total_ml"] = (leftMl ?? 0) + (rightMl ?? 0)
            }
            if let id {
                try await SupabaseAPI.shared.updatePump(token: token, id: id, pump: row)
            } else {
                try await SupabaseAPI.shared.insertPump(token: token, familyId: familyId, babyId: baby.id, pump: row)
            }
            activePumpStart = nil
            try await loadFamily()
        }
    }

    func deletePump(_ id: UUID) async {
        await run {
            guard let token = session?.accessToken else { return }
            try await SupabaseAPI.shared.deletePump(token: token, id: id)
            try await loadFamily()
        }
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
            baby = nil
            feeds = []
            diapers = []
            pumps = []
            return
        }
        baby = try await SupabaseAPI.shared.baby(token: token, familyId: familyId)
        feeds = try await SupabaseAPI.shared.feeds(token: token, familyId: familyId)
        diapers = try await SupabaseAPI.shared.diapers(token: token, familyId: familyId)
        pumps = try await SupabaseAPI.shared.pumps(token: token, familyId: familyId)
    }

    func refreshLiveActivity() async {
        await LiveActivityManager.shared.sync(
            babyName: babyName,
            lastFeed: lastFeed,
            unit: unit,
            activeStart: activeFeedStart,
            activeLabel: activeFeedType?.label
        )
    }

    private func run(_ work: () async throws -> Void) async {
        busy = true
        error = nil
        do { try await work() } catch { self.error = error.localizedDescription }
        busy = false
    }
}
