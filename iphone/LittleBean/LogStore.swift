import Foundation

/// Every log, kept as one JSON file: `{"format": "little-bean", "version": 1, "docs": {path: document}}`.
/// The same format is used for backups and for bringing logs over from the Claude artifact.
final class LogStore {
    typealias Document = [String: Any]

    enum Failure: LocalizedError {
        case unreadable, notABackup, badPath(String), badDocument

        var errorDescription: String? {
            switch self {
            case .unreadable: return "The saved logs could not be read."
            case .notABackup: return "That file is not a Little Bean backup."
            case .badPath(let path): return "Unexpected record: \(path)"
            case .badDocument: return "That entry could not be read."
            }
        }
    }

    static var defaultFile: URL {
        URL.applicationSupportDirectory.appending(path: "LittleBean/logs.json")
    }

    private let file: URL
    private var docs: [String: Document]?

    init(file: URL) {
        self.file = file
    }

    /// Reads the file once. A damaged file throws and is never overwritten.
    func load() throws -> [String: Document] {
        if let docs { return docs }
        guard FileManager.default.fileExists(atPath: file.path) else {
            docs = [:]
            return [:]
        }
        guard let data = try? Data(contentsOf: file), let read = try? Self.decode(data) else { throw Failure.unreadable }
        docs = read
        return read
    }

    func set(_ path: String, json: String) throws {
        guard Self.isValid(path) else { throw Failure.badPath(path) }
        guard let doc = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? Document else { throw Failure.badDocument }
        var next = try load()
        next[path] = doc
        try save(next)
    }

    func delete(_ path: String) throws {
        var next = try load()
        guard next.removeValue(forKey: path) != nil else { return }
        try save(next)
    }

    func export() throws -> Data {
        try Self.encode(load())
    }

    /// Adds what this iPhone does not have yet. An entry that is already here is never changed,
    /// so the same file can be imported twice, or a newer one later, without duplicates.
    func merge(_ data: Data) throws -> (added: Int, kept: Int) {
        let incoming = try Self.decode(data)
        var next = try load()
        var added = 0, kept = 0
        for (path, doc) in incoming {
            // A running timer belongs to the moment the backup was made.
            if path.hasPrefix("live/") { continue }
            if path == "settings/main" {
                // Settings are a profile, not an entry. Take them until a birth date is set here.
                if (next[path]?["dob"] as? String ?? "").isEmpty { next[path] = doc }
                continue
            }
            if next[path] == nil {
                next[path] = doc
                added += 1
            } else {
                kept += 1
            }
        }
        try save(next)
        return (added, kept)
    }

    /// Writes to disk first, then updates memory, so a failed save never looks saved.
    private func save(_ next: [String: Document]) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Self.encode(next).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        docs = next
    }

    private static func encode(_ docs: [String: Document]) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["format": "little-bean", "version": 1, "docs": docs], options: [.sortedKeys])
    }

    private static func decode(_ data: Data) throws -> [String: Document] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              root["format"] as? String == "little-bean", root["version"] as? Int == 1,
              let docs = root["docs"] as? [String: Document]
        else { throw Failure.notABackup }
        if let bad = docs.keys.first(where: { !isValid($0) }) { throw Failure.badPath(bad) }
        return docs
    }

    private static func isValid(_ path: String) -> Bool {
        path.wholeMatch(of: /months\/\d{4}-\d{2}\/events\/[\w.-]+|(settings|live|obs|checks|completions|lessonsRead|journal)\/[\w.-]+/) != nil
    }
}
