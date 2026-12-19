import Foundation

enum APIError: LocalizedError {
    case notConfigured
    case message(String)
    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Add the Project YBAB Supabase URL and anon key in Settings."
        case .message(let m): return m
        }
    }
}

final class SupabaseAPI {
    static let shared = SupabaseAPI()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let c = try decoder.singleValueContainer()
            let raw = try c.decode(String.self)
            if let date = ISO8601.parse(raw) { return date }
            throw DecodingError.dataCorruptedError(in: c, debugDescription: "Bad date \(raw)")
        }
        return d
    }()

    private func request(_ path: String, method: String = "GET", token: String?, body: Data? = nil, extra: [String: String] = [:]) throws -> URLRequest {
        guard SupabaseConfig.isConfigured else { throw APIError.notConfigured }
        guard let url = URL(string: SupabaseConfig.url.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + path) else {
            throw APIError.message("Invalid Supabase URL")
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(token ?? SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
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

    func baby(token: String, familyId: UUID) async throws -> BabyProfile? {
        let data = try await send(try request("/rest/v1/baby_profiles?family_id=eq.\(familyId.uuidString)&select=id,family_id,nickname,date_of_birth&limit=1", token: token))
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

    func insertFeed(token: String, familyId: UUID, babyId: UUID, feed: [String: Any]) async throws {
        var row = feed
        row["family_id"] = familyId.uuidString
        row["baby_id"] = babyId.uuidString
        let body = try JSONSerialization.data(withJSONObject: row)
        _ = try await send(try request("/rest/v1/feed_logs", method: "POST", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func updateFeed(token: String, id: UUID, feed: [String: Any]) async throws {
        let body = try JSONSerialization.data(withJSONObject: feed)
        _ = try await send(try request("/rest/v1/feed_logs?id=eq.\(id.uuidString)", method: "PATCH", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func deleteFeed(token: String, id: UUID) async throws {
        _ = try await send(try request("/rest/v1/feed_logs?id=eq.\(id.uuidString)", method: "DELETE", token: token))
    }

    func insertDiaper(token: String, familyId: UUID, babyId: UUID, diaper: [String: Any]) async throws {
        var row = diaper
        row["family_id"] = familyId.uuidString
        row["baby_id"] = babyId.uuidString
        let body = try JSONSerialization.data(withJSONObject: row)
        _ = try await send(try request("/rest/v1/diaper_logs", method: "POST", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func updateDiaper(token: String, id: UUID, diaper: [String: Any]) async throws {
        let body = try JSONSerialization.data(withJSONObject: diaper)
        _ = try await send(try request("/rest/v1/diaper_logs?id=eq.\(id.uuidString)", method: "PATCH", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func deleteDiaper(token: String, id: UUID) async throws {
        _ = try await send(try request("/rest/v1/diaper_logs?id=eq.\(id.uuidString)", method: "DELETE", token: token))
    }

    func insertPump(token: String, familyId: UUID, babyId: UUID, pump: [String: Any]) async throws {
        var row = pump
        row["family_id"] = familyId.uuidString
        row["baby_id"] = babyId.uuidString
        let body = try JSONSerialization.data(withJSONObject: row)
        _ = try await send(try request("/rest/v1/pump_logs", method: "POST", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func updatePump(token: String, id: UUID, pump: [String: Any]) async throws {
        let body = try JSONSerialization.data(withJSONObject: pump)
        _ = try await send(try request("/rest/v1/pump_logs?id=eq.\(id.uuidString)", method: "PATCH", token: token, body: body, extra: ["Prefer": "return=minimal"]))
    }

    func deletePump(token: String, id: UUID) async throws {
        _ = try await send(try request("/rest/v1/pump_logs?id=eq.\(id.uuidString)", method: "DELETE", token: token))
    }

    func rpc(_ name: String, token: String, payload: [String: Any]) async throws -> Data {
        let body = try JSONSerialization.data(withJSONObject: payload)
        return try await send(try request("/rest/v1/rpc/\(name)", method: "POST", token: token, body: body))
    }
}
