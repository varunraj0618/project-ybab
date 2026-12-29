import WidgetKit
import SwiftUI
import AppIntents

// The colors of the Little Bean app: a tile for each activity (coral feed, violet pump, yellow diaper), plum ink, deep purple at night.
private func dyn(_ light: UInt32, _ dark: UInt32, la: CGFloat = 1, da: CGFloat = 1) -> Color {
    func c(_ v: UInt32, _ a: CGFloat) -> UIColor { UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: a) }
    return Color(UIColor { $0.userInterfaceStyle == .dark ? c(dark, da) : c(light, la) })
}
private enum P {
    static let plum = Color(red: 0x35/255, green: 0x16/255, blue: 0x4A/255)
    static let ink = dyn(0x35164A, 0xFFFFFF)
    static let gray = dyn(0x35164A, 0xDCCFF5, la: 0xE0/255)
    static let well = dyn(0xFFFFFF, 0x432679, la: 0x9E/255)
    static let btn = dyn(0x35164A, 0xFF9F7A)
    static let btnInk = dyn(0xFFFFFF, 0x35164A)
    static let tabBg = dyn(0x35164A, 0x432679, la: 0x2B/255)
    static let tabLit = dyn(0xFFFFFF, 0x7048C4)
    static let check = dyn(0x0B5A3C, 0x86E3B4)
    static func tile(_ mode: String) -> Color { mode == "pump" ? dyn(0xB9A2FF, 0x2B1457) : mode == "diaper" ? dyn(0xFFD23F, 0x2B1457) : dyn(0xFF9873, 0x2B1457) }
    static let mint = dyn(0x86E3B4, 0x0F4A38)
}

struct BottleShape: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var a = Path()
        a.move(to: p(0.34, 0.2)); a.addCurve(to: p(0.42, 0.05), control1: p(0.34, 0.14), control2: p(0.42, 0.12))
        a.addCurve(to: p(0.58, 0.05), control1: p(0.42, 0), control2: p(0.58, 0)); a.addCurve(to: p(0.66, 0.2), control1: p(0.58, 0.12), control2: p(0.66, 0.14)); a.closeSubpath()
        a.addRect(CGRect(origin: p(0.12, 0.24), size: CGSize(width: 0.76 * r.width, height: 0.10 * r.height)))
        a.move(to: p(0.06, 0.39)); a.addLine(to: p(0.94, 0.39)); a.addLine(to: p(0.94, 0.88)); a.addCurve(to: p(0.76, 1), control1: p(0.94, 0.97), control2: p(0.88, 1))
        a.addLine(to: p(0.24, 1)); a.addCurve(to: p(0.06, 0.88), control1: p(0.12, 1), control2: p(0.06, 0.97)); a.closeSubpath()
        return a
    }
}

struct FeedEntry: TimelineEntry {
    let date: Date
    let data: LBData
    let state: LBWidgetState
}

struct FeedProvider: TimelineProvider {
    func placeholder(in context: Context) -> FeedEntry { FeedEntry(date: Date(), data: LBData(docs: [:]), state: LBWidgetState()) }
    func getSnapshot(in context: Context, completion: @escaping (FeedEntry) -> Void) {
        Task { completion(FeedEntry(date: Date(), data: LBData(docs: await LBStore.shared.snapshot()), state: LBWidgetState.load())) }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<FeedEntry>) -> Void) {
        Task {
            if !context.isPreview { _ = await LBStore.shared.sync() }
            let now = Date(), data = LBData(docs: await LBStore.shared.snapshot()), st = LBWidgetState.load()
            // A new entry when a confirmation ends, when undo runs out, and at midnight for the day's count.
            var times = [now]
            if let d = st.done, d.until > now { times.append(d.until.addingTimeInterval(context.family == .systemSmall && !d.undone ? 46 : 1)) }
            if let u = st.undoable() { let end = u.t.addingTimeInterval(LBWidgetState.undoWindow + 1); if end > now { times.append(end) } }
            if let mid = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0, second: 1), matchingPolicy: .nextTime) { times.append(mid) }
            let entries = times.sorted().map { FeedEntry(date: $0, data: data, state: st) }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(5 * 60))))
        }
    }
}

private extension FeedEntry {
    var mode: String { state.modeNow(date) }
    var logged: LBWidgetState.Done? { state.logged(date) }
    var removed: LBWidgetState.Done? { state.removed(date) }
    var last: LBEntry? { data.lastFeed }
    var presets: [Double] { [50, 60, 70, 80, 90, 100] }
    var nextMl: Double { presets.min { abs($0 - data.lastBottleMl) <= abs($1 - data.lastBottleMl) } ?? 80 }
    var pick: Double { min(200, max(5, ((state.pick ?? (mode == "pump" ? data.lastPumpMl : data.lastBottleMl)) / 5).rounded() * 5)) }
    var headLine: String {
        if let r = removed { return "Removed " + (r.kind == "diaper" ? "diaper" : "\(Int(r.ml)) ml") }
        if let e = last { return "Fed " + e.t.formatted(date: .omitted, time: .shortened) + " · " + e.what }
        return "First bottle, in ml"
    }
    func said(_ d: LBWidgetState.Done) -> String {
        d.kind == "pump" ? "\(Int(d.ml)) ml pumped" : d.kind == "diaper" ? (d.diaper.isEmpty ? "Diaper" : d.diaper + " diaper") : "\(Int(d.ml)) ml" + (d.formula ? " formula" : " breast milk")
    }
}

private func txt(_ s: String, _ size: CGFloat, _ w: Font.Weight, _ c: Color = P.ink) -> Text { Text(s).font(.system(size: size, weight: w, design: .rounded)).foregroundColor(c) }

struct Badge: View {
    let name: String; let d: CGFloat
    var body: some View {
        ZStack { Circle().fill(Color(red: 0x8F/255, green: 0xD0/255, blue: 1))
            if let f = name.trimmingCharacters(in: .whitespaces).first { txt(String(f).uppercased(), 17, .bold, P.plum).privacySensitive() }
            else { Image(systemName: "figure.child").font(.system(size: 15, weight: .bold)).foregroundColor(P.plum) } }
        .frame(width: d, height: d)
    }
}

struct DarkButton: View {
    let title: String; var sub: String? = nil; var height: CGFloat = 40; var icon: String? = nil; var font: CGFloat = 15
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) { if let icon { Image(systemName: icon).font(.system(size: 17, weight: .bold)) }; Text(title).font(.system(size: font, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7) }
            if let sub { Text(sub).font(.system(size: 13, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7) }
        }
        .foregroundColor(P.btnInk).frame(maxWidth: .infinity).frame(height: height).background(P.btn, in: sub == nil ? AnyShape(Capsule()) : AnyShape(RoundedRectangle(cornerRadius: 14)))
    }
}

struct CircleIcon: View {
    let name: String
    var body: some View { Image(systemName: name).font(.system(size: 17, weight: .bold)).foregroundColor(P.ink).frame(width: 36, height: 36).background(P.well, in: Circle()) }
}

struct Hero: View {
    let e: FeedEntry; let font: CGFloat; let label: String; let lf: CGFloat
    var body: some View {
        VStack(alignment: .leading, spacing: lf < 15 ? 0 : 2) {
            txt(label, lf, .regular, P.gray).lineLimit(1).minimumScaleFactor(0.7)
            if let last = e.last {
                Text(last.t, style: .timer).font(.system(size: font, weight: .bold, design: .rounded)).monospacedDigit().foregroundColor(P.ink).lineLimit(1).minimumScaleFactor(0.7)
            } else { txt("No feeds yet", font >= 34 ? 20 : 17, .bold).lineLimit(1) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct UndoButton: View {
    let e: FeedEntry
    var body: some View {
        let hot = e.logged != nil
        Button(intent: WidgetUndoIntent()) {
            HStack(spacing: 4) { Image(systemName: "arrow.uturn.backward").font(.system(size: 15, weight: .bold)); Text("Undo").font(.system(size: 13, weight: .bold, design: .rounded)) }
                .foregroundColor(hot ? P.btnInk : P.ink).frame(width: 78, height: 36).background(hot ? dyn(0x35164A, 0x86E3B4) : P.well, in: Capsule())
        }.buttonStyle(.plain).opacity(e.state.undoable(e.date) == nil ? 0 : 1).disabled(e.state.undoable(e.date) == nil)
    }
}

struct Corner: View {
    let e: FeedEntry
    var body: some View {
        HStack(spacing: 8) {
            Badge(name: e.data.name, d: 32)
            Button(intent: WidgetRefreshIntent()) { Image(systemName: "arrow.clockwise").font(.system(size: 17)).foregroundColor(P.gray).frame(width: 32, height: 32) }.buttonStyle(.plain)
        }.frame(width: 80, height: 36, alignment: .trailing)
    }
}

struct Tabs: View {
    let e: FeedEntry; let h: CGFloat
    var body: some View {
        let modes = ["feed", "pump", "diaper"], names = ["feed": "Feed", "pump": "Pump", "diaper": "Diaper"], at = modes.firstIndex(of: e.mode) ?? 0
        GeometryReader { g in
            let w = g.size.width / 3
            ZStack(alignment: .topLeading) {
                Capsule().fill(P.tabBg)
                Capsule().fill(P.tabLit).frame(width: w - 4, height: h - 4).offset(x: w * CGFloat(at) + 2, y: 2).animation(.snappy(duration: 0.35), value: at)
                HStack(spacing: 0) {
                    ForEach(Array(modes.enumerated()), id: \.offset) { i, m in
                        Button(intent: WidgetModeIntent(to: m)) {
                            HStack(spacing: 6) {
                                if m == "feed" { BottleShape().fill(P.ink).frame(width: 10, height: 17) } else { Image(systemName: m == "pump" ? "drop.halffull" : "figure.child").font(.system(size: 15)).foregroundColor(P.ink) }
                                txt(names[m]!, 15, i == at ? .bold : .semibold)
                            }.frame(width: w, height: h)
                        }.buttonStyle(.plain)
                    }
                }
            }
        }.frame(height: h).padding(.horizontal, -4)
    }
}

struct Stepper: View {
    let e: FeedEntry; let by: Int
    var body: some View {
        let v = e.pick
        HStack(spacing: 0) {
            Button(intent: WidgetNudgeIntent(by: -by)) { CircleIcon(name: "minus") }.buttonStyle(.plain).opacity(v <= 5 ? 0 : 1)
            VStack(spacing: 0) { txt("\(Int(v))", 20, .bold).monospacedDigit().contentTransition(.numericText()); txt("ml", 13, .semibold) }.frame(width: 48, height: 40)
            Button(intent: WidgetNudgeIntent(by: by)) { CircleIcon(name: "plus") }.buttonStyle(.plain).opacity(v >= 200 ? 0 : 1)
        }.frame(height: 40)
    }
}

struct DoneRow: View {
    let e: FeedEntry; let d: LBWidgetState.Done; let h: CGFloat
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: h > 40 ? 48 : 34)).foregroundColor(P.check).symbolEffect(.bounce, value: d.t)
            VStack(alignment: .leading, spacing: 0) {
                txt("Logged " + d.t.formatted(date: .omitted, time: .shortened), h > 40 ? 15 : 13, .semibold).minimumScaleFactor(0.8)
                txt(e.said(d), h > 40 ? 20 : 17, .bold).minimumScaleFactor(0.7).lineLimit(1)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.frame(height: h).padding(.horizontal, -4).transition(.scale)
    }
}

struct Controls: View {
    let e: FeedEntry; let tall: Bool
    var body: some View {
        let ml = Int(e.pick), sub = "Log \(ml) ml", h: CGFloat = tall ? 84 : 40
        if let d = e.logged { DoneRow(e: e, d: d, h: h) }
        else if e.mode == "diaper" {
            HStack(spacing: 8) { ForEach(["Wet", "Dirty", "Mixed"], id: \.self) { d in Button(intent: LogDiaperIntent(type: LBDiaperType(rawValue: d.lowercased())!)) { DarkButton(title: d, sub: "Log diaper", height: h) }.buttonStyle(.plain) } }
                .frame(height: h).padding(.horizontal, -4)
        } else {
            VStack(spacing: 8) {
                if tall {
                    HStack(spacing: 8) { ForEach(e.presets.map { Int($0) }, id: \.self) { p in
                        Button(intent: WidgetPickIntent(ml: p)) { txt("\(p)", 15, p == ml ? .bold : .semibold).monospacedDigit().frame(maxWidth: .infinity).frame(height: 36).background(p == ml ? P.tabLit : P.tabBg, in: Capsule()) }.buttonStyle(.plain) } }
                        .frame(height: 36).padding(.horizontal, -4)
                }
                HStack(spacing: 8) {
                    Stepper(e: e, by: tall ? 5 : 10)
                    if e.mode == "pump" { Button(intent: LogPumpIntent(ml: ml)) { DarkButton(title: "Pumped milk", sub: sub) }.buttonStyle(.plain) }
                    else {
                        Button(intent: LogBottleIntent(ml: ml, formula: false)) { DarkButton(title: "Breast", sub: sub) }.buttonStyle(.plain)
                        Button(intent: LogBottleIntent(ml: ml, formula: true)) { DarkButton(title: "Formula", sub: sub) }.buttonStyle(.plain)
                    }
                }.frame(height: 40).padding(.horizontal, -4)
            }.frame(height: h)
        }
    }
}

struct Chip: View {
    let e: LBEntry
    var body: some View {
        ZStack {
            Circle().fill(e.kind == .pump ? P.tile("pump") : e.kind == .diaper ? P.tile("diaper") : e.formula ? dyn(0xFFF0C2, 0xF4CC97) : dyn(0xFFE3D8, 0xFF9F7A))
            if e.kind == .pump || e.kind == .diaper { Image(systemName: e.kind == .pump ? "drop.halffull" : "drop.fill").font(.system(size: 15)).foregroundColor(P.plum) }
            else { BottleShape().fill(P.plum).frame(width: 11, height: 18) }
        }.frame(width: 28, height: 28)
    }
}

struct Rows: View {
    let e: FeedEntry; let room: CGFloat
    var body: some View {
        let list = Array(e.data.entries.suffix(30).reversed()), n = e.data.today(e.date).count
        let k = max(1, Int((room - 32) / 33)), h = min(48, (room - 32) / CGFloat(k))
        VStack(alignment: .leading, spacing: 0) {
            txt("\(n) " + (n == 1 ? "feed today" : "feeds today"), 17, .semibold).frame(height: 32)
            if list.isEmpty { HStack(spacing: 12) { Chip(e: LBEntry(path: "", t: Date(), kind: .bottle, ml: 0, minutes: 0, formula: false, diaper: "")); txt("Feeds you log show here", 15, .regular, P.gray) } }
            ForEach(list.prefix(k), id: \.path) { x in
                HStack(spacing: 10) {
                    Chip(e: x)
                    txt(x.t.formatted(date: .omitted, time: .shortened), 15, .bold).monospacedDigit().frame(width: 72, alignment: .leading).minimumScaleFactor(0.8)
                    if !Calendar.current.isDate(x.t, inSameDayAs: e.date) { txt(x.t.formatted(.dateTime.weekday(.abbreviated)), 15, .regular, P.gray) }
                    Spacer(minLength: 0)
                    txt(x.what + (x.kind == .bottle && x.ml > 0 ? (x.formula ? " · formula" : "") : ""), 15, .semibold).lineLimit(1).minimumScaleFactor(0.7)
                }.frame(height: h)
            }
            Spacer(minLength: 0)
        }
    }
}

struct FeedWidgetView: View {
    @Environment(\.widgetFamily) var family
    let e: FeedEntry
    var body: some View {
        Group {
            switch family {
            case .systemSmall: small
            case .systemMedium:
                VStack(alignment: .leading, spacing: 0) {
                    top(font: 24, label: e.headLine, lf: 13).padding(.top, -4)
                    Spacer(minLength: 0)
                    Tabs(e: e, h: 32)
                    Spacer(minLength: 8).frame(maxHeight: 8)
                    Controls(e: e, tall: false).padding(.bottom, -4)
                }
            case .accessoryCircular: circular
            case .accessoryRectangular: rectangular
            case .accessoryInline: Text(e.last.map { "Fed " + $0.t.formatted(date: .omitted, time: .shortened) + " · " + $0.what } ?? "No feeds yet").lineLimit(1).minimumScaleFactor(0.6)
            default:
                GeometryReader { g in
                    VStack(alignment: .leading, spacing: 0) {
                        top(font: 28, label: e.headLine, lf: 13)
                        Spacer(minLength: 8).frame(maxHeight: 8)
                        Tabs(e: e, h: 36)
                        Spacer(minLength: 8).frame(maxHeight: 8)
                        Controls(e: e, tall: family == .systemExtraLarge)
                        Spacer(minLength: 16).frame(maxHeight: 16)
                        Rows(e: e, room: max(80, g.size.height - 160))
                    }
                }
            }
        }
        .containerBackground(for: .widget) { e.logged != nil ? P.mint : P.tile(e.mode) }
    }

    func top(font: CGFloat, label: String, lf: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 8) { Hero(e: e, font: font, label: label, lf: lf); UndoButton(e: e); Corner(e: e) }
    }

    var small: some View {
        let m = e.mode, next = ["feed": "pump", "pump": "diaper", "diaper": "feed"][m] ?? "feed"
        return VStack(alignment: .leading, spacing: 0) {
            if let d = e.logged {
                HStack(spacing: 6) { Image(systemName: "checkmark.circle.fill").font(.system(size: 34)).foregroundColor(P.check).symbolEffect(.bounce, value: d.t); txt("Logged", 17, .bold) }
                Spacer(minLength: 4).frame(maxHeight: 4)
                txt(e.said(d), 15, .bold).minimumScaleFactor(0.7).lineLimit(1)
                txt(d.t.formatted(date: .omitted, time: .shortened), 13, .regular, P.gray)
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    Button(intent: WidgetModeIntent(to: "feed")) { DarkButton(title: "Done", height: 36) }.buttonStyle(.plain)
                    Button(intent: WidgetUndoIntent()) { CircleIcon(name: "arrow.uturn.backward") }.buttonStyle(.plain)
                }.frame(height: 36).padding(.horizontal, -4).padding(.bottom, -4)
            } else {
                txt(e.removed != nil ? e.headLine : "Since last feed", 13, .regular, P.gray).lineLimit(1)
                if let last = e.last { Text(last.t, style: .timer).font(.system(size: 28, weight: .bold, design: .rounded)).monospacedDigit().foregroundColor(P.ink).lineLimit(1).minimumScaleFactor(0.6).frame(height: 34) }
                else { txt("First feed", 17, .bold).frame(height: 34) }
                txt(e.last.map { $0.t.formatted(date: .omitted, time: .shortened) + " · " + $0.what } ?? "Amounts in ml", 13, .regular, P.gray).lineLimit(1)
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    if m == "diaper" { Button(intent: LogDiaperIntent(type: .wet)) { DarkButton(title: "+ Diaper", height: 36) }.buttonStyle(.plain) }
                    else if m == "pump" { Button(intent: LogPumpIntent(ml: Int(e.pick))) { DarkButton(title: "Pump \(Int(e.pick))", height: 36) }.buttonStyle(.plain) }
                    else { Button(intent: LogBottleIntent(ml: Int(e.nextMl), formula: e.state.formula)) { DarkButton(title: "Feed \(Int(e.nextMl))", height: 36) }.buttonStyle(.plain) }
                    Button(intent: WidgetModeIntent(to: next)) { CircleIcon(name: "arrow.left.arrow.right") }.buttonStyle(.plain)
                }.frame(height: 36).padding(.horizontal, -4).padding(.bottom, -4)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // iOS draws these in one color over the wallpaper, so each stands on its own soft panel, in heavy type.
    var circular: some View {
        ZStack {
            Circle().fill(Color.black.opacity(0.5))
            VStack(spacing: 0) {
                Image(systemName: "figure.child").font(.system(size: 18, weight: .bold))
                if let last = e.last { Text(last.t, style: .timer).font(.system(size: 15, weight: .heavy, design: .rounded)).monospacedDigit().multilineTextAlignment(.center).frame(width: 48).lineLimit(1).minimumScaleFactor(0.6) }
                else { Text("Feed").font(.system(size: 15, weight: .heavy, design: .rounded)) }
            }
        }
    }
    var rectangular: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.5))
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "figure.child").font(.system(size: 18, weight: .bold))
                    if let last = e.last { Text(last.t, style: .timer).font(.system(size: 24, weight: .heavy, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6) }
                    else { Text("No feeds yet").font(.system(size: 15, weight: .heavy, design: .rounded)).lineLimit(1) }
                }
                Text(e.last.map { "Fed " + $0.t.formatted(date: .omitted, time: .shortened) + " · " + $0.what } ?? "Log in Little Bean").font(.system(size: 15, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.6)
            }.padding(.horizontal, 10)
        }
    }
}

struct FeedWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LittleBeanFeeds", provider: FeedProvider()) { e in FeedWidgetView(e: e) }
            .configurationDisplayName("Little Bean feeds")
            .description("Time since the last feed, and quick logs for feeds, pumping and diapers.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
            .contentMarginsDisabled()
    }
}
