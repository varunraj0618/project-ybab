import Foundation
import UserNotifications

/// One log entry as the widget shows it.
struct LBEntry: Hashable {
    enum Kind: String { case bottle, nursing, pump, diaper }
    let path: String
    let t: Date
    let kind: Kind
    let ml: Double
    let minutes: Double
    let formula: Bool
    let diaper: String // Wet, Dirty, Mixed, Dry or ""

    var isFeed: Bool { kind == .bottle || kind == .nursing }
    var amount: String { "\(Int(ml.rounded())) ml" }
    /// What the widget says about it: "90 ml", "12 min", "Wet diaper", "Pumped 80 ml".
    var what: String {
        switch kind {
        case .diaper: return diaper.isEmpty ? "Diaper" : diaper + " diaper"
        case .pump: return "Pumped " + amount
        case .bottle: return ml > 0 ? amount : "nursing"
        case .nursing: return minutes > 0 ? "\(Int(minutes.rounded())) min" : "nursing"
        }
    }
    var milkWord: String { kind == .bottle ? (formula ? " formula" : " breast milk") : "" }
    var said: String { kind == .pump ? amount + " pumped" : what + milkWord }
}

/// Reads the family's documents into what the widget, the control and the alert need.
struct LBData {
    let entries: [LBEntry]      // oldest first
    let liveFeedStart: Date?
    let name: String
    let milkFormula: Bool
    let flatMinutes: Int

    static let diaperNames = ["wet": "Wet", "dirty": "Dirty", "mixed": "Mixed", "dry": "Dry"]

    init(docs: [String: [String: Any]]) {
        var list: [LBEntry] = []
        for (path, d) in docs where path.hasPrefix("months/") && path.contains("/events/") {
            guard let kind = d["kind"] as? String, let tms = (d["t"] as? NSNumber)?.doubleValue else { continue }
            let t = Date(timeIntervalSince1970: tms / 1000)
            let ml = (d["ml"] as? NSNumber)?.doubleValue ?? 0
            switch kind {
            case "feed":
                let type = d["type"] as? String ?? ""
                if type.hasPrefix("breast_nursing") {
                    let dur = (d["dur"] as? NSNumber)?.doubleValue ?? 0
                    list.append(LBEntry(path: path, t: t, kind: .nursing, ml: 0, minutes: dur / 60, formula: false, diaper: ""))
                } else {
                    list.append(LBEntry(path: path, t: t, kind: .bottle, ml: ml, minutes: 0, formula: type == "formula_bottle", diaper: ""))
                }
            case "pump": list.append(LBEntry(path: path, t: t, kind: .pump, ml: ml, minutes: 0, formula: false, diaper: ""))
            case "diaper": list.append(LBEntry(path: path, t: t, kind: .diaper, ml: 0, minutes: 0, formula: false, diaper: Self.diaperNames[d["type"] as? String ?? ""] ?? ""))
            default: continue
            }
        }
        entries = list.sorted { $0.t < $1.t }
        if let live = docs["live/feed"], let s = (live["startedAt"] as? NSNumber)?.doubleValue { liveFeedStart = Date(timeIntervalSince1970: s / 1000) } else { liveFeedStart = nil }
        let set = docs["settings/main"] ?? [:]
        name = (set["name"] as? String) ?? ""
        milkFormula = (set["milk"] as? String) == "formula_bottle"
        flatMinutes = (set["flat"] as? NSNumber)?.intValue ?? 40
    }

    var feeds: [LBEntry] { entries.filter { $0.isFeed } }
    var lastFeed: LBEntry? { feeds.last }
    var lastBottleMl: Double { entries.last { $0.kind == .bottle && $0.ml > 0 }?.ml ?? 80 }
    var lastPumpMl: Double { entries.last { $0.kind == .pump && $0.ml > 0 }?.ml ?? 80 }
    func today(_ now: Date = Date()) -> [LBEntry] { feeds.filter { Calendar.current.isDate($0.t, inSameDayAs: now) } }
}

/// Writes log entries in the same shape the Little Bean page writes them.
enum LBLog {
    static func monthKey(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month], from: d)
        return String(format: "%04d-%02d", c.year ?? 2026, c.month ?? 1)
    }
    static func newId() -> String {
        let abc = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")
        return String((0..<20).map { _ in abc.randomElement()! })
    }

    /// Adds an entry and returns its path. kind: bottle, pump or diaper.
    @discardableResult
    static func add(kind: String, ml: Double = 0, formula: Bool = false, diaper: String = "", at now: Date = Date()) async -> String {
        let t = (now.timeIntervalSince1970 * 1000).rounded()
        let coll = "months/\(monthKey(now))/events"
        let path = coll + "/" + newId()
        let null = NSNull()
        let data: [String: Any]
        switch kind {
        case "pump": data = ["kind": "pump", "t": t, "end": t, "dur": null, "lml": null, "rml": null, "ml": ml.rounded(), "notes": ""]
        case "diaper": data = ["kind": "diaper", "t": t, "type": diaper.lowercased(), "size": null, "notes": ""]
        default: data = ["kind": "feed", "t": t, "end": t, "type": formula ? "formula_bottle" : "breast_milk_bottle", "dur": null, "l": null, "r": null, "last": null, "ml": ml.rounded(), "notes": ""]
        }
        await LBStore.shared.set(path, coll: coll, data: data)
        if kind == "bottle" { await LBAlert.reschedule() }
        _ = await LBStore.shared.sync()
        return path
    }

    static func remove(_ path: String) async {
        let coll = String(path[..<(path.lastIndex(of: "/") ?? path.endIndex)])
        await LBStore.shared.set(path, coll: coll, data: nil)
        await LBAlert.reschedule()
        _ = await LBStore.shared.sync()
    }
}

/// The alert a set number of minutes after the newest feed began, as the page's setting asks.
enum LBAlert {
    static let id = "littlebean.flat"
    static func reschedule() async {
        let data = LBData(docs: await LBStore.shared.snapshot())
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        let start = [data.lastFeed?.t, data.liveFeedStart].compactMap { $0 }.max()
        guard data.flatMinutes > 0, let start else { return }
        let due = start.addingTimeInterval(TimeInterval(data.flatMinutes * 60))
        let wait = due.timeIntervalSinceNow
        guard wait > 30 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Little Bean"
        content.body = "\(data.flatMinutes) min since feed started. Baby sleeps flat, on the back"
        content.sound = .default
        if #available(iOS 15.0, *) { content.interruptionLevel = .timeSensitive }
        let req = UNNotificationRequest(identifier: id, content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false))
        try? await center.add(req)
    }
}
