import Foundation

/// Where the app keeps its files and how it reaches Supabase.
enum LBConfig {
    /// The App Group shared with the widget. Sideloading tools rename it, and list the new name under ALTAppGroups.
    static var appGroup: String {
        if let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String], let first = groups.first { return first }
        return "group.app.littlebean.shell"
    }

    static var containerURL: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) { return url }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }

    static var defaults: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }

    static var supabaseURL: String { (Bundle.main.object(forInfoDictionaryKey: "LBSupabaseURL") as? String) ?? "https://ubyikxxofaydkstwmcrf.supabase.co" }
    /// The server's public key: built in when the build has it, otherwise carried in the family code and kept here.
    static var supabaseKey: String {
        if let k = Bundle.main.object(forInfoDictionaryKey: "LBSupabaseKey") as? String, k.count > 20, !k.hasPrefix("$(") { return k }
        return defaults.string(forKey: "littlebean.serverKey") ?? ""
    }

    /// A family code is the family's secret, then a dash and the server's public key, so a new iPhone needs nothing else.
    static func split(code: String) -> (family: String, server: String?) {
        let c = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let dash = c.firstIndex(of: "-") else { return (c, nil) }
        return (String(c[..<dash]), String(c[c.index(after: dash)...]))
    }
    /// A setup code is short, like BEAN-7KQ4-M9XP, and is swapped once for this iPhone's own family key.
    static func isSetupCode(_ code: String) -> Bool {
        var c = code.uppercased().filter { $0.isLetter || $0.isNumber }
        if c.hasPrefix("BEAN") { c.removeFirst(4) }
        let ok = Set("23456789ABCDEFGHJKMNPQRSTUVWXYZ")
        return c.count == 8 && c.allSatisfy { ok.contains($0) }
    }
    static func code(family: String) -> String { supabaseKey.isEmpty ? family : family + "-" + supabaseKey }
}
