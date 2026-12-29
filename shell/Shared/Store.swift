import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// One change to a document: data nil means it was deleted.
struct LBChange {
    let path: String
    let coll: String
    let data: [String: Any]?
    var json: [String: Any] { ["path": path, "coll": coll, "data": data ?? NSNull()] }
}

/// The family's documents, kept in a file in the App Group so the app and the widget read the same logs,
/// and synced with Supabase through the lb_push and lb_pull functions.
actor LBStore {
    static let shared = LBStore()

    private var docs: [String: [String: Any]] = [:]
    private var colls: [String: String] = [:]
    private var outbox: [[String: Any]] = []
    private var since: String?
    private var loadedStamp: Date?
    private(set) var pulledOnce = false

    private var fileURL: URL { LBConfig.containerURL.appendingPathComponent("littlebean-store.json") }
    private var keyURL: URL { LBConfig.containerURL.appendingPathComponent("littlebean-family.json") }

    // MARK: family

    func familyKey() -> String? {
        guard let d = try? Data(contentsOf: keyURL), let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        return o["key"] as? String
    }

    func setFamilyKey(_ code: String?) {
        var key = code
        if let code { let parts = LBConfig.split(code: code); key = parts.family; if let srv = parts.server, !srv.isEmpty { LBConfig.defaults.set(srv, forKey: "littlebean.serverKey") } }
        if let key { let d = try? JSONSerialization.data(withJSONObject: ["key": key]); try? d?.write(to: keyURL, options: .atomic) }
        else { try? FileManager.default.removeItem(at: keyURL) }
        docs = [:]; colls = [:]; outbox = []; since = nil; pulledOnce = false
        save()
    }

    static func newFamilyKey() -> String {
        var bytes = [UInt8](repeating: 0, count: 24)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: file

    /// Reads the file again if the widget or the app changed it since.
    func load() {
        let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        let stamp = attrs?[.modificationDate] as? Date
        if stamp != nil, stamp == loadedStamp { return }
        guard let d = try? Data(contentsOf: fileURL), let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { loadedStamp = stamp; return }
        docs = o["docs"] as? [String: [String: Any]] ?? [:]
        colls = o["colls"] as? [String: String] ?? [:]
        outbox = o["outbox"] as? [[String: Any]] ?? []
        since = o["since"] as? String
        pulledOnce = (o["pulled"] as? Bool) ?? false
        loadedStamp = stamp
    }

    private func save() {
        let o: [String: Any] = ["docs": docs, "colls": colls, "outbox": outbox, "since": since ?? NSNull(), "pulled": pulledOnce]
        if let d = try? JSONSerialization.data(withJSONObject: o) {
            try? d.write(to: fileURL, options: .atomic)
            loadedStamp = (try? FileManager.default.attributesOfItem(atPath: fileURL.path))?[.modificationDate] as? Date
        }
    }

    func snapshot() -> [String: [String: Any]] { load(); return docs }
    func doc(_ path: String) -> [String: Any]? { load(); return docs[path] }

    // MARK: writes

    func set(_ path: String, coll: String, data: [String: Any]?) {
        load()
        if let data { docs[path] = data; colls[path] = coll } else { docs.removeValue(forKey: path); colls.removeValue(forKey: path) }
        outbox.removeAll { ($0["path"] as? String) == path }
        outbox.append(["path": path, "coll": coll, "data": data ?? NSNull(), "deleted": data == nil])
        save()
        Self.reloadWidgets()
    }

    static func reloadWidgets() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        if #available(iOS 18.0, *) { ControlCenter.shared.reloadAllControls() }
        #endif
    }

    // MARK: sync

    private func rpc(_ name: String, _ body: [String: Any]) async throws -> Any {
        guard let url = URL(string: LBConfig.supabaseURL + "/rest/v1/rpc/" + name) else { throw URLError(.badURL) }
        var req = URLRequest(url: url, timeoutInterval: 20)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(LBConfig.supabaseKey, forHTTPHeaderField: "apikey")
        if LBConfig.supabaseKey.hasPrefix("eyJ") { req.setValue("Bearer " + LBConfig.supabaseKey, forHTTPHeaderField: "Authorization") }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

    func createFamily(_ key: String) async -> Bool { (try? await rpc("lb_create_family", ["p_key": key])) as? Bool == true }
    /// Swaps a one-time setup code for a key of this iPhone's own on the same family.
    func claim(_ code: String, key: String) async -> Bool { (try? await rpc("lb_claim", ["p_code": code, "p_key": key])) as? Bool == true }
    /// Checks a family code before using it. The code may carry the server key, which is kept for the check.
    func familyExists(_ code: String) async -> Bool {
        let parts = LBConfig.split(code: code)
        if let srv = parts.server, !srv.isEmpty { LBConfig.defaults.set(srv, forKey: "littlebean.serverKey") }
        return (try? await rpc("lb_join", ["p_key": parts.family])) as? Bool == true
    }

    /// Sends what is waiting, then fetches what changed. Returns the changes that came from elsewhere.
    @discardableResult
    func sync() async -> [LBChange] {
        load()
        guard let key = familyKey() else { return [] }
        if !outbox.isEmpty {
            let batch = Array(outbox.prefix(400))
            if (try? await rpc("lb_push", ["p_key": key, "p_docs": batch])) != nil {
                load()
                // Only what was sent leaves the outbox: a document changed again meanwhile stays to go next time.
                outbox.removeAll { item in batch.contains { sent in NSDictionary(dictionary: sent).isEqual(to: item) } }
                save()
            } else { return [] }
        }
        guard let rows = try? await rpc("lb_pull", ["p_key": key, "p_since": since ?? NSNull()]) as? [[String: Any]] else { return [] }
        load()
        let pending = Set(outbox.compactMap { $0["path"] as? String })
        var changes: [LBChange] = []
        for r in rows {
            guard let path = r["path"] as? String else { continue }
            if let t = r["updated_at"] as? String { since = t }
            if pending.contains(path) { continue }
            let coll = (r["coll"] as? String) ?? ""
            let deleted = (r["deleted"] as? Bool) ?? false
            let data = deleted ? nil : r["data"] as? [String: Any]
            let before = docs[path]
            if let data { docs[path] = data; colls[path] = coll } else { docs.removeValue(forKey: path) }
            let same = (before == nil && data == nil) || (before != nil && data != nil && NSDictionary(dictionary: before!).isEqual(to: data!))
            if !same { changes.append(LBChange(path: path, coll: coll, data: data)) }
        }
        let first = !pulledOnce
        pulledOnce = true
        save()
        if !changes.isEmpty || first { Self.reloadWidgets() }
        if rows.count >= 2000 { changes += await sync() }
        return changes
    }
}
