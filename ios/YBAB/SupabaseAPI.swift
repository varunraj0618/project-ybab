import Foundation

enum APIError: LocalizedError {
    case notConfigured
    case message(String)
    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Add the Little Bean Supabase URL and anon key in Settings."
        case .message(let m): return m
        }
    }
}

final class SupabaseAPI {
    static let shared = SupabaseAPI()
    private let decoder = JSONDecoder.ybab

    private func request(_ path: String, method: String = "GET", token: String?, body: Data? = nil, extra: [String: String] = [:], contentType: String = "application/json") throws -> URLRequest {
        guard SupabaseConfig.isConfigured else { throw APIError.notConfigured }
        guard let url = URL(string: SupabaseConfig.url.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + path) else {
            throw APIError.message("Invalid Supabase URL")
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(token ?? SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        extra.forEach { req.setValue($0.value, forHTTPHeaderField: $0.key) }
        req.httpBody = body
        return req
    }

    private func send(_ req: URLRequest) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        if (200..<300).contains(code) { return data }
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let msg = (obj["error_description"] as? String) ?? (obj["msg"] as? String) ?? (obj["message"] as? String) ?? (obj["error"] as? String)
            throw APIError.message(msg ?? "Request failed (\(code))")
        }
        throw APIError.message("Request failed (\(code))")
    }

    func signIn(email: String, password: String) async throws -> AuthSession {
        let body = try JSONSerialization.data(withJSONObject: ["email": email, "password": password])
        let data = try await send(try request("/auth/v1/token?grant_type=password", method: "POST", token: nil, body: body))
        return try decoder.decode(AuthSession.self, from: data)
    }

    func signUp(email: String, password: String) async throws -> AuthSession? {
        let body = try JSONSerialization.data(withJSONObject: ["email": email, "password": password])
        let data = try await send(try request("/auth/v1/signup", method: "POST", token: nil, body: body))
        if let session = try? decoder.decode(AuthSession.self, from: data), !session.accessToken.isEmpty {
            return session
        }
        return nil
    }

    func refresh(_ session: AuthSession) async throws -> AuthSession {
        let body = try JSONSerialization.data(withJSONObject: ["refresh_token": session.refreshToken])
        let data = try await send(try request("/auth/v1/token?grant_type=refresh_token", method: "POST", token: nil, body: body))
        return try decoder.decode(AuthSession.self, from: data)
    }

    func membership(token: String, userId: UUID) async throws -> UUID? {
        let data = try await send(try request("/rest/v1/family_members?user_id=eq.\(userId.uuidString)&select=family_id&limit=1", token: token))
        return try decoder.decode([FamilyMembership].self, from: data).first?.familyId
    }

    func family(token: String, familyId: UUID) async throws -> FamilyRecord? {
        struct Row: Codable { var id: UUID; var name: String }
        let data = try await send(try request("/rest/v1/families?id=eq.\(familyId.uuidString)&select=id,name&limit=1", token: token))
        return try decoder.decode([Row].self, from: data).first.map { FamilyRecord(id: $0.id, name: $0.name) }
    }

    func members(token: String, familyId: UUID) async throws -> [FamilyMember] {
        struct Row: Codable {
            var user_id: UUID
            var family_id: UUID
            var member_role: String
            var joined_at: Date
        }
        struct ProfileRow: Codable {
            var id: UUID
            var display_name: String
            var role: String
        }
        let memberData = try await send(try request("/rest/v1/family_members?family_id=eq.\(familyId.uuidString)&select=user_id,family_id,member_role,joined_at", token: token))
        let rows = try decoder.decode([Row].self, from: memberData)
        let ids = rows.map(\.user_id.uuidString).joined(separator: ",")
        var names: [UUID: ProfileRow] = [:]
        if !ids.isEmpty {
            let profileData = try await send(try request("/rest/v1/profiles?id=in.(\(ids))&select=id,display_name,role", token: token))
            for p in try decoder.decode([ProfileRow].self, from: profileData) { names[p.id] = p }
        }
        return rows.map { row in
            let p = names[row.user_id]
            return FamilyMember(
                userId: row.user_id, familyId: row.family_id,
                displayName: p?.display_name ?? "Parent", role: p?.role ?? "Caregiver",
                memberRole: row.member_role, joinedAt: row.joined_at
            )
        }
    }

    func baby(token: String, familyId: UUID) async throws -> BabyProfile? {
        let data = try await send(try request("/rest/v1/baby_profiles?family_id=eq.\(familyId.uuidString)&select=id,family_id,nickname,date_of_birth,due_date,use_corrected_age&limit=1", token: token))
        return try decoder.decode([BabyProfile].self, from: data).first
    }

    func feeds(token: String, familyId: UUID) async throws -> [FeedLog] {
        let data = try await send(try request("/rest/v1/feed_logs?family_id=eq.\(familyId.uuidString)&select=*&order=started_at.desc&limit=500", token: token))
        return try decoder.decode([FeedLog].self, from: data)
    }

    func diapers(token: String, familyId: UUID) async throws -> [DiaperLog] {
        let data = try await send(try request("/rest/v1/diaper_logs?family_id=eq.\(familyId.uuidString)&select=*&order=changed_at.desc&limit=500", token: token))
        return try decoder.decode([DiaperLog].self, from: data)
    }

    func pumps(token: String, familyId: UUID) async throws -> [PumpLog] {
        let data = try await send(try request("/rest/v1/pump_logs?family_id=eq.\(familyId.uuidString)&select=*&order=started_at.desc&limit=500", token: token))
        return try decoder.decode([PumpLog].self, from: data)
    }

    func solids(token: String, familyId: UUID) async throws -> [SolidLog] {
        let data = try await send(try request("/rest/v1/solid_logs?family_id=eq.\(familyId.uuidString)&select=*&order=logged_at.desc&limit=500", token: token))
        return try decoder.decode([SolidLog].self, from: data)
    }

    func sleeps(token: String, familyId: UUID) async throws -> [SleepLog] {
        let data = try await send(try request("/rest/v1/sleep_logs?family_id=eq.\(familyId.uuidString)&select=*&order=started_at.desc&limit=500", token: token))
        return try decoder.decode([SleepLog].self, from: data)
    }

    func growth(token: String, familyId: UUID) async throws -> [GrowthLog] {
        let data = try await send(try request("/rest/v1/growth_logs?family_id=eq.\(familyId.uuidString)&select=*&order=measured_at.desc&limit=500", token: token))
        return try decoder.decode([GrowthLog].self, from: data)
    }

    func activities(token: String, familyId: UUID) async throws -> [ActivityLog] {
        let data = try await send(try request("/rest/v1/activity_logs?family_id=eq.\(familyId.uuidString)&select=*&order=started_at.desc&limit=500", token: token))
        return try decoder.decode([ActivityLog].self, from: data)
    }

    func health(token: String, familyId: UUID) async throws -> [HealthLog] {
        let data = try await send(try request("/rest/v1/health_logs?family_id=eq.\(familyId.uuidString)&select=*&order=logged_at.desc&limit=500", token: token))
        return try decoder.decode([HealthLog].self, from: data)
    }

    func observations(token: String, familyId: UUID) async throws -> [Observation] {
        let data = try await send(try request("/rest/v1/developmental_observations?family_id=eq.\(familyId.uuidString)&select=*", token: token))
        return try decoder.decode([Observation].self, from: data)
    }

    func activityCompletions(token: String, familyId: UUID) async throws -> [ActivityCompletion] {
        let data = try await send(try request("/rest/v1/activity_completions?family_id=eq.\(familyId.uuidString)&select=*&order=completed_on.desc&limit=500", token: token))
        return try decoder.decode([ActivityCompletion].self, from: data)
    }

    func lessonCompletions(token: String, familyId: UUID) async throws -> [LessonCompletion] {
        let data = try await send(try request("/rest/v1/lesson_completions?family_id=eq.\(familyId.uuidString)&select=*", token: token))
        return try decoder.decode([LessonCompletion].self, from: data)
    }

    func journal(token: String, familyId: UUID) async throws -> [JournalEntry] {
        let data = try await send(try request("/rest/v1/journal_entries?family_id=eq.\(familyId.uuidString)&select=*&order=entry_date.desc", token: token))
        var entries = try decoder.decode([JournalEntry].self, from: data)
        struct Att: Codable { var journal_entry_id: UUID; var storage_path: String }
        let attData = try await send(try request("/rest/v1/journal_attachments?family_id=eq.\(familyId.uuidString)&select=journal_entry_id,storage_path", token: token))
        let photos = Dictionary(uniqueKeysWithValues: (try decoder.decode([Att].self, from: attData)).map { ($0.journal_entry_id, $0.storage_path) })
        for i in entries.indices { entries[i].photoPath = photos[entries[i].id] }
        return entries
    }

    func events(token: String, familyId: UUID) async throws -> [FamilyEvent] {
        let data = try await send(try request("/rest/v1/family_activity_events?family_id=eq.\(familyId.uuidString)&select=*&order=created_at.desc&limit=50", token: token))
        return try decoder.decode([FamilyEvent].self, from: data)
    }

    func invitations(token: String, familyId: UUID) async throws -> [FamilyInvitation] {
        let data = try await send(try request("/rest/v1/family_invitations?family_id=eq.\(familyId.uuidString)&select=id,family_id,email,expires_at,accepted_at,revoked_at,created_at&order=created_at.desc&limit=10", token: token))
        return try decoder.decode([FamilyInvitation].self, from: data)
    }

    func insertFeed(token: String, familyId: UUID, babyId: UUID, feed: [String: Any]) async throws {
        try await insert("feed_logs", token: token, familyId: familyId, babyId: babyId, row: feed)
    }
    func updateFeed(token: String, id: UUID, feed: [String: Any]) async throws { try await patch("feed_logs", token: token, id: id, row: feed) }
    func deleteFeed(token: String, id: UUID) async throws { try await delete("feed_logs", token: token, id: id) }

    func insertDiaper(token: String, familyId: UUID, babyId: UUID, diaper: [String: Any]) async throws {
        try await insert("diaper_logs", token: token, familyId: familyId, babyId: babyId, row: diaper)
    }
    func updateDiaper(token: String, id: UUID, diaper: [String: Any]) async throws { try await patch("diaper_logs", token: token, id: id, row: diaper) }
    func deleteDiaper(token: String, id: UUID) async throws { try await delete("diaper_logs", token: token, id: id) }

    func insertPump(token: String, familyId: UUID, babyId: UUID, pump: [String: Any]) async throws {
        try await insert("pump_logs", token: token, familyId: familyId, babyId: babyId, row: pump)
    }
    func updatePump(token: String, id: UUID, pump: [String: Any]) async throws { try await patch("pump_logs", token: token, id: id, row: pump) }
    func deletePump(token: String, id: UUID) async throws { try await delete("pump_logs", token: token, id: id) }

    func insertSolid(token: String, familyId: UUID, babyId: UUID, solid: [String: Any]) async throws {
        try await insert("solid_logs", token: token, familyId: familyId, babyId: babyId, row: solid)
    }
    func updateSolid(token: String, id: UUID, solid: [String: Any]) async throws { try await patch("solid_logs", token: token, id: id, row: solid) }
    func deleteSolid(token: String, id: UUID) async throws { try await delete("solid_logs", token: token, id: id) }

    func insertSleep(token: String, familyId: UUID, babyId: UUID, sleep: [String: Any]) async throws -> UUID? {
        var next = sleep
        next["family_id"] = familyId.uuidString
        next["baby_id"] = babyId.uuidString
        let body = try JSONSerialization.data(withJSONObject: next)
        let data = try await send(try request("/rest/v1/sleep_logs", method: "POST", token: token, body: body, extra: ["Prefer": "return=representation"]))
        struct Created: Codable { var id: UUID }
        return try? decoder.decode([Created].self, from: data).first?.id
    }
    func updateSleep(token: String, id: UUID, sleep: [String: Any]) async throws { try await patch("sleep_logs", token: token, id: id, row: sleep) }
    func deleteSleep(token: String, id: UUID) async throws { try await delete("sleep_logs", token: token, id: id) }

    func insertGrowth(token: String, familyId: UUID, babyId: UUID, growth: [String: Any]) async throws {
        try await insert("growth_logs", token: token, familyId: familyId, babyId: babyId, row: growth)
    }
    func updateGrowth(token: String, id: UUID, growth: [String: Any]) async throws { try await patch("growth_logs", token: token, id: id, row: growth) }
    func deleteGrowth(token: String, id: UUID) async throws { try await delete("growth_logs", token: token, id: id) }

    func insertActivity(token: String, familyId: UUID, babyId: UUID, activity: [String: Any]) async throws -> UUID? {
        var next = activity
        next["family_id"] = familyId.uuidString
        next["baby_id"] = babyId.uuidString
        let body = try JSONSerialization.data(withJSONObject: next)
        let data = try await send(try request("/rest/v1/activity_logs", method: "POST", token: token, body: body, extra: ["Prefer": "return=representation"]))
        struct Created: Codable { var id: UUID }
        return try? decoder.decode([Created].self, from: data).first?.id
    }
    func updateActivity(token: String, id: UUID, activity: [String: Any]) async throws { try await patch("activity_logs", token: token, id: id, row: activity) }
    func deleteActivity(token: String, id: UUID) async throws { try await delete("activity_logs", token: token, id: id) }

    func insertHealth(token: String, familyId: UUID, babyId: UUID, health: [String: Any]) async throws {
        try await insert("health_logs", token: token, familyId: familyId, babyId: babyId, row: health)
    }
    func updateHealth(token: String, id: UUID, health: [String: Any]) async throws { try await patch("health_logs", token: token, id: id, row: health) }
    func deleteHealth(token: String, id: UUID) async throws { try await delete("health_logs", token: token, id: id) }

    func upsertObservation(token: String, familyId: UUID, babyId: UUID, skillId: String, status: String, notes: String, observedOn: String?) async throws {
        var row: [String: Any] = [
            "family_id": familyId.uuidString, "baby_id": babyId.uuidString,
            "skill_slug": skillId, "status": status, "notes": notes,
        ]
        if let observedOn { row["observed_on"] = observedOn } else { row["observed_on"] = NSNull() }
        let body = try JSONSerialization.data(withJSONObject: row)
        _ = try await send(try request("/rest/v1/developmental_observations?on_conflict=baby_id,skill_slug", method: "POST", token: token, body: body, extra: ["Prefer": "resolution=merge-duplicates,return=minimal"]))
    }

    func setActivityDone(token: String, familyId: UUID, babyId: UUID, activityId: String, date: String, done: Bool, feedback: String) async throws {
        if done {
            let row: [String: Any] = [
                "family_id": familyId.uuidString, "baby_id": babyId.uuidString,
                "activity_slug": activityId, "completed_on": date, "feedback": feedback,
            ]
            let body = try JSONSerialization.data(withJSONObject: row)
            _ = try await send(try request("/rest/v1/activity_completions?on_conflict=baby_id,activity_slug,completed_on", method: "POST", token: token, body: body, extra: ["Prefer": "resolution=merge-duplicates,return=minimal"]))
        } else {
            _ = try await send(try request("/rest/v1/activity_completions?baby_id=eq.\(babyId.uuidString)&activity_slug=eq.\(activityId)&completed_on=eq.\(date)", method: "DELETE", token: token))
        }
    }

    func setLessonDone(token: String, familyId: UUID, babyId: UUID, lessonId: String, done: Bool) async throws {
        if done {
            let row: [String: Any] = ["family_id": familyId.uuidString, "baby_id": babyId.uuidString, "lesson_slug": lessonId]
            let body = try JSONSerialization.data(withJSONObject: row)
            _ = try await send(try request("/rest/v1/lesson_completions?on_conflict=baby_id,lesson_slug", method: "POST", token: token, body: body, extra: ["Prefer": "resolution=merge-duplicates,return=minimal"]))
        } else {
            _ = try await send(try request("/rest/v1/lesson_completions?baby_id=eq.\(babyId.uuidString)&lesson_slug=eq.\(lessonId)", method: "DELETE", token: token))
        }
    }

    func saveJournal(token: String, familyId: UUID, babyId: UUID, id: UUID?, category: String, title: String, description: String, entryDate: String, ageDays: Int) async throws -> UUID {
        let row: [String: Any] = [
            "family_id": familyId.uuidString, "baby_id": babyId.uuidString,
            "category": category, "title": title, "description": description,
            "entry_date": entryDate, "baby_age_days": ageDays,
        ]
        if let id {
            try await patch("journal_entries", token: token, id: id, row: row)
            return id
        }
        let body = try JSONSerialization.data(withJSONObject: row)
        let data = try await send(try request("/rest/v1/journal_entries", method: "POST", token: token, body: body, extra: ["Prefer": "return=representation"]))
        struct Created: Codable { var id: UUID }
        if let created = try? decoder.decode([Created].self, from: data).first { return created.id }
        throw APIError.message("Could not save the memory.")
    }

    func deleteJournal(token: String, id: UUID) async throws {
        try await delete("journal_entries", token: token, id: id)
    }

    func uploadJournalPhoto(token: String, familyId: UUID, entryId: UUID, jpeg: Data) async throws {
        let path = "\(familyId.uuidString)/\(entryId.uuidString)/\(UUID().uuidString).jpg"
        _ = try await send(try request("/storage/v1/object/family-photos/\(path)", method: "POST", token: token, body: jpeg, extra: ["x-upsert": "false"], contentType: "image/jpeg"))
        let row: [String: Any] = ["family_id": familyId.uuidString, "journal_entry_id": entryId.uuidString, "storage_path": path, "mime_type": "image/jpeg"]
        let body = try JSONSerialization.data(withJSONObject: row)
        _ = try await send(try request("/rest/v1/journal_attachments", method: "POST", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func signedPhotoURL(token: String, path: String) async throws -> URL? {
        let body = try JSONSerialization.data(withJSONObject: ["expiresIn": 600])
        let data = try await send(try request("/storage/v1/object/sign/family-photos/\(path)", method: "POST", token: token, body: body))
        struct Signed: Codable { var signedURL: String?; var signedUrl: String? }
        let signed = try decoder.decode(Signed.self, from: data)
        let raw = signed.signedURL ?? signed.signedUrl
        guard let raw else { return nil }
        if raw.hasPrefix("http") { return URL(string: raw) }
        return URL(string: SupabaseConfig.url.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/storage/v1" + raw)
    }

    func updateBaby(token: String, id: UUID, patch: [String: Any]) async throws {
        try await self.patch("baby_profiles", token: token, id: id, row: patch)
    }

    func updateProfile(token: String, userId: UUID, displayName: String, role: String) async throws {
        let body = try JSONSerialization.data(withJSONObject: ["display_name": displayName, "role": role])
        _ = try await send(try request("/rest/v1/profiles?id=eq.\(userId.uuidString)", method: "PATCH", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func submitFeedback(token: String, userId: UUID, feature: String, rating: Int, feedback: String, bug: String) async throws {
        let row: [String: Any] = [
            "user_id": userId.uuidString, "feature": feature, "rating": rating,
            "feedback": feedback, "bug_description": bug, "app_version": "6.0",
        ]
        let body = try JSONSerialization.data(withJSONObject: row)
        _ = try await send(try request("/rest/v1/beta_feedback", method: "POST", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func rpc(_ name: String, token: String, payload: [String: Any]) async throws -> Data {
        let body = try JSONSerialization.data(withJSONObject: payload)
        return try await send(try request("/rest/v1/rpc/\(name)", method: "POST", token: token, body: body))
    }

    private func insert(_ table: String, token: String, familyId: UUID, babyId: UUID, row: [String: Any]) async throws {
        var next = row
        next["family_id"] = familyId.uuidString
        next["baby_id"] = babyId.uuidString
        let body = try JSONSerialization.data(withJSONObject: next)
        _ = try await send(try request("/rest/v1/\(table)", method: "POST", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    private func patch(_ table: String, token: String, id: UUID, row: [String: Any]) async throws {
        let body = try JSONSerialization.data(withJSONObject: row)
        _ = try await send(try request("/rest/v1/\(table)?id=eq.\(id.uuidString)", method: "PATCH", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    private func delete(_ table: String, token: String, id: UUID) async throws {
        _ = try await send(try request("/rest/v1/\(table)?id=eq.\(id.uuidString)", method: "DELETE", token: token))
    }
}
