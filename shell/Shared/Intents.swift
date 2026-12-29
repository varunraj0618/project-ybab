import AppIntents
import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// What the widget remembers between taps: the picked log, the picked amount, the milk, and the last thing logged on it.
struct LBWidgetState: Codable {
    struct Done: Codable { var path: String; var t: Date; var kind: String; var ml: Double; var formula: Bool; var diaper: String; var until: Date; var undone: Bool }
    struct Recent: Codable { var path: String; var t: Date; var kind: String; var ml: Double; var formula: Bool; var diaper: String }
    var mode: String = "feed"
    var pick: Double? = nil
    var formula: Bool = false
    var done: Done? = nil
    var recent: [Recent] = []
    var quick: Date? = nil       // when the Control Center button last logged
    var quickPath: String? = nil

    static let key = "littlebean.widgetState"
    static func load() -> LBWidgetState {
        guard let d = LBConfig.defaults.data(forKey: key), let s = try? JSONDecoder().decode(LBWidgetState.self, from: d) else { return LBWidgetState() }
        return s
    }
    func save() { if let d = try? JSONEncoder().encode(self) { LBConfig.defaults.set(d, forKey: Self.key) } }

    static let shown: TimeInterval = 15, undoWindow: TimeInterval = 2 * 3600
    func logged(_ now: Date = Date()) -> Done? { guard let d = done, !d.undone, d.until > now else { return nil }; return d }
    func removed(_ now: Date = Date()) -> Done? { guard let d = done, d.undone, d.until > now else { return nil }; return d }
    func modeNow(_ now: Date = Date()) -> String {
        if let d = done, !d.undone, d.until <= now { return "feed" }
        return ["feed", "pump", "diaper"].contains(mode) ? mode : "feed"
    }
    func undoable(_ now: Date = Date()) -> Recent? { recent.filter { now.timeIntervalSince($0.t) < Self.undoWindow }.max { $0.t < $1.t } }

    mutating func record(path: String, kind: String, ml: Double, formula: Bool, diaper: String, now: Date = Date()) {
        recent = (recent.filter { $0.path != path } + [Recent(path: path, t: now, kind: kind, ml: ml, formula: formula, diaper: diaper)]).suffix(5)
        done = Done(path: path, t: now, kind: kind, ml: ml, formula: formula, diaper: diaper, until: now.addingTimeInterval(Self.shown), undone: false)
        mode = kind == "bottle" ? "feed" : kind
        pick = nil
    }
}

private func clampMl(_ v: Double) -> Double { min(200, max(5, (v / 5).rounded() * 5)) }

// MARK: logging, from Siri, Shortcuts and the widget

struct LogBottleIntent: AppIntent {
    static var title: LocalizedStringResource = "Log a bottle"
    static var description = IntentDescription("Logs a bottle feed in Little Bean.")
    @Parameter(title: "Amount (ml)", default: 0) var ml: Int
    @Parameter(title: "Formula", default: false) var formula: Bool
    @Parameter(title: "Use the widget's milk", default: true) var widgetMilk: Bool
    init() {}
    init(ml: Int, formula: Bool) { self.ml = ml; self.formula = formula; self.widgetMilk = false }
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let data = LBData(docs: await LBStore.shared.snapshot())
        var st = LBWidgetState.load()
        let amount = ml > 0 ? Double(ml) : data.lastBottleMl
        let fo = widgetMilk && ml == 0 ? st.formula : formula
        let path = await LBLog.add(kind: "bottle", ml: amount, formula: fo)
        st = LBWidgetState.load(); st.formula = fo
        st.record(path: path, kind: "bottle", ml: amount, formula: fo, diaper: ""); st.save()
        LBStore.reloadWidgets()
        return .result(dialog: "Logged \(Int(amount)) ml \(fo ? "formula" : "breast milk").")
    }
}

struct LogPumpIntent: AppIntent {
    static var title: LocalizedStringResource = "Log pumped milk"
    static var description = IntentDescription("Logs a pumping session in Little Bean.")
    @Parameter(title: "Amount (ml)", default: 0) var ml: Int
    init() {}
    init(ml: Int) { self.ml = ml }
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let data = LBData(docs: await LBStore.shared.snapshot())
        let amount = ml > 0 ? Double(ml) : data.lastPumpMl
        let path = await LBLog.add(kind: "pump", ml: amount)
        var st = LBWidgetState.load(); st.record(path: path, kind: "pump", ml: amount, formula: false, diaper: ""); st.save()
        LBStore.reloadWidgets()
        return .result(dialog: "Logged \(Int(amount)) ml pumped.")
    }
}

enum LBDiaperType: String, AppEnum {
    case wet, dirty, mixed, dry
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Diaper"
    static var caseDisplayRepresentations: [LBDiaperType: DisplayRepresentation] = [.wet: "Wet", .dirty: "Dirty", .mixed: "Mixed", .dry: "Dry"]
}

struct LogDiaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Log a diaper"
    static var description = IntentDescription("Logs a diaper in Little Bean.")
    @Parameter(title: "Type", default: .wet) var type: LBDiaperType
    init() {}
    init(type: LBDiaperType) { self.type = type }
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let name = LBData.diaperNames[type.rawValue] ?? "Wet"
        let path = await LBLog.add(kind: "diaper", diaper: name)
        var st = LBWidgetState.load(); st.record(path: path, kind: "diaper", ml: 0, formula: false, diaper: name); st.save()
        LBStore.reloadWidgets()
        return .result(dialog: "Logged a \(name.lowercased()) diaper.")
    }
}

// MARK: widget-only taps

struct WidgetModeIntent: AppIntent {
    static var title: LocalizedStringResource = "Pick a log"
    static var isDiscoverable = false
    @Parameter(title: "Log") var to: String
    init() {}
    init(to: String) { self.to = to }
    func perform() async throws -> some IntentResult {
        var st = LBWidgetState.load(); st.mode = ["feed", "pump", "diaper"].contains(to) ? to : "feed"; st.pick = nil; st.done = nil; st.save()
        return .result()
    }
}

struct WidgetPickIntent: AppIntent {
    static var title: LocalizedStringResource = "Pick an amount"
    static var isDiscoverable = false
    @Parameter(title: "Amount") var ml: Int
    init() {}
    init(ml: Int) { self.ml = ml }
    func perform() async throws -> some IntentResult { var st = LBWidgetState.load(); st.pick = clampMl(Double(ml)); st.save(); return .result() }
}

struct WidgetNudgeIntent: AppIntent {
    static var title: LocalizedStringResource = "Change the amount"
    static var isDiscoverable = false
    @Parameter(title: "By") var by: Int
    init() {}
    init(by: Int) { self.by = by }
    func perform() async throws -> some IntentResult {
        let data = LBData(docs: await LBStore.shared.snapshot())
        var st = LBWidgetState.load()
        let cur = st.pick ?? clampMl(st.modeNow() == "pump" ? data.lastPumpMl : data.lastBottleMl)
        let size = Double(abs(by == 0 ? 5 : by)), v = cur / size
        st.pick = clampMl((by > 0 ? floor(v) + 1 : ceil(v) - 1) * size); st.save()
        return .result()
    }
}

struct WidgetUndoIntent: AppIntent {
    static var title: LocalizedStringResource = "Undo the last log"
    static var isDiscoverable = false
    init() {}
    func perform() async throws -> some IntentResult {
        var st = LBWidgetState.load()
        guard let e = st.undoable() else { return .result() }
        await LBLog.remove(e.path)
        st = LBWidgetState.load()
        st.recent.removeAll { $0.path == e.path }
        st.done = .init(path: e.path, t: e.t, kind: e.kind, ml: e.ml, formula: e.formula, diaper: e.diaper, until: Date().addingTimeInterval(LBWidgetState.shown), undone: true)
        st.mode = e.kind == "bottle" ? "feed" : e.kind
        st.pick = e.ml > 0 ? e.ml : nil
        st.save()
        LBStore.reloadWidgets()
        return .result()
    }
}

struct WidgetRefreshIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh"
    static var isDiscoverable = false
    init() {}
    func perform() async throws -> some IntentResult { _ = await LBStore.shared.sync(); return .result() }
}

/// Control Center: one press logs a feed, a second within 10 seconds makes it pumped milk, a third a diaper, a fourth takes it back.
struct ControlPressIntent: AppIntent {
    static var title: LocalizedStringResource = "Log baby care"
    static var description = IntentDescription("Logs a feed. Press again within 10 seconds for pumped milk, a third time for a diaper.")
    init() {}
    func perform() async throws -> some IntentResult {
        let data = LBData(docs: await LBStore.shared.snapshot())
        var st = LBWidgetState.load()
        let now = Date()
        if let q = st.quick, let p = st.quickPath, now.timeIntervalSince(q) < 10, let prev = st.recent.first(where: { $0.path == p }) {
            await LBLog.remove(p)
            st = LBWidgetState.load(); st.recent.removeAll { $0.path == p }
            if prev.kind == "diaper" { st.quick = nil; st.quickPath = nil; st.save(); LBStore.reloadWidgets(); return .result() }
            let path: String
            if prev.kind == "pump" { path = await LBLog.add(kind: "diaper", diaper: ""); st = LBWidgetState.load(); st.record(path: path, kind: "diaper", ml: 0, formula: false, diaper: "") }
            else { let ml = data.lastPumpMl; path = await LBLog.add(kind: "pump", ml: ml); st = LBWidgetState.load(); st.record(path: path, kind: "pump", ml: ml, formula: false, diaper: "") }
            st.quick = now; st.quickPath = path; st.save()
        } else {
            let presets: [Double] = [50, 60, 70, 80, 90, 100]
            let ml = presets.min { abs($0 - data.lastBottleMl) < abs($1 - data.lastBottleMl) } ?? 80
            let path = await LBLog.add(kind: "bottle", ml: ml, formula: st.formula)
            st = LBWidgetState.load(); st.record(path: path, kind: "bottle", ml: ml, formula: st.formula, diaper: "")
            st.quick = now; st.quickPath = path; st.save()
        }
        LBStore.reloadWidgets()
        return .result()
    }
}
