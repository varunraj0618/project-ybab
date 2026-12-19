import Foundation

enum SupabaseConfig {
    static let defaultsURL = "https://ubyikxxofaydkstwmcrf.supabase.co"
    static let siteURL = "https://varunraj0618.github.io/project-ybab/"

    static var url: String {
        if let stored = UserDefaults.standard.string(forKey: "ybab.supabaseURL"), !stored.isEmpty { return stored }
        if let bundled = Bundle.main.object(forInfoDictionaryKey: "YBABSupabaseURL") as? String, bundled.hasPrefix("https://"), !bundled.contains("YOUR-") {
            return bundled
        }
        return defaultsURL
    }

    static var anonKey: String {
        if let stored = UserDefaults.standard.string(forKey: "ybab.supabaseAnonKey"), stored.count > 20 { return stored }
        if let bundled = Bundle.main.object(forInfoDictionaryKey: "YBABSupabaseAnonKey") as? String, bundled.count > 20, !bundled.hasPrefix("your-") {
            return bundled
        }
        return ""
    }

    static var isConfigured: Bool { url.hasPrefix("https://") && anonKey.count > 20 }

    static func save(url: String, anonKey: String) {
        UserDefaults.standard.set(url.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "ybab.supabaseURL")
        UserDefaults.standard.set(anonKey.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "ybab.supabaseAnonKey")
    }
}
