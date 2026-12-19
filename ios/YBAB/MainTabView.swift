import SwiftUI
import WebKit

struct MainTabView: View {
    var body: some View {
        TabView {
            TodayTrackerView().tabItem { Label("Today", systemImage: "drop.fill") }
            ReportsScreen().tabItem { Label("Reports", systemImage: "chart.bar.fill") }
            DevelopmentScreen().tabItem { Label("Develop", systemImage: "book.fill") }
        }
        .tint(YBABTheme.lavender)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
    }
}

struct TodayTrackerView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var live: LiveActivityManager
    @State private var bottleType: FeedType?
    @State private var diaperType: DiaperType?
    @State private var showPump = false
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Time since last feed").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mist)
                        if let last = store.lastFeed {
                            Text(last.startedAt, style: .timer)
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .foregroundStyle(YBABTheme.ivory)
                            Text(TrackerMath.detail(for: last, unit: store.unit)).foregroundStyle(YBABTheme.lavender)
                        } else {
                            Text("—").font(.largeTitle.bold()).foregroundStyle(YBABTheme.ivory)
                        }
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Last diaper").font(.caption).foregroundStyle(YBABTheme.mist)
                                Text(store.lastDiaper?.diaperType.label ?? "—").font(.headline).foregroundStyle(YBABTheme.ivory)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("Last pump").font(.caption).foregroundStyle(YBABTheme.mist)
                                Text(store.lastPump.map { TrackerMath.displayQuantity($0.resolvedTotalMl, unit: store.unit) } ?? "—")
                                    .font(.headline).foregroundStyle(YBABTheme.ivory)
                            }
                        }
                        Picker("Unit", selection: Binding(get: { store.unit }, set: { store.setUnit($0) })) {
                            Text("mL").tag(VolumeUnit.ml)
                            Text("oz").tag(VolumeUnit.oz)
                        }
                        .pickerStyle(.segmented)
                    }
                    .liquidGlassCard()

                    if let start = store.activeFeedStart {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Nursing \(store.activeFeedType?.label ?? "")").foregroundStyle(YBABTheme.lavender)
                            Text(start, style: .timer).font(.largeTitle.monospacedDigit()).foregroundStyle(YBABTheme.ivory)
                            Button("Save feed") { Task { await store.saveActiveNursing() } }.buttonStyle(PrimaryButton())
                        }
                        .liquidGlassCard(tint: YBABTheme.lavender)
                    }
                    if let start = store.activePumpStart {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Pumping").foregroundStyle(YBABTheme.pump)
                            Text(start, style: .timer).font(.largeTitle.monospacedDigit()).foregroundStyle(YBABTheme.ivory)
                            Button("Save pump") { showPump = true }.buttonStyle(PrimaryButton())
                        }
                        .liquidGlassCard(tint: YBABTheme.pump)
                    }

                    Text("Log a pump").font(.headline).foregroundStyle(YBABTheme.ivory)
                    HStack {
                        Button("Start pump timer") { store.startPump() }
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .liquidGlassCard(radius: 16, tint: YBABTheme.pump)
                            .disabled(store.activePumpStart != nil)
                        Button("Manual pump") { showPump = true }
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .liquidGlassCard(radius: 16, tint: YBABTheme.pump)
                    }

                    Text("Log a feed").font(.headline).foregroundStyle(YBABTheme.ivory)
                    HStack {
                        ForEach([FeedType.breastNursingLeft, .breastNursingRight, .breastNursingBoth]) { t in
                            Button(t.label.replacingOccurrences(of: "Nursing · ", with: "")) { store.startNursing(t) }
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .liquidGlassCard(radius: 16)
                                .disabled(store.activeFeedStart != nil)
                        }
                    }
                    HStack {
                        Button("Breast milk bottle") { bottleType = .breastMilkBottle }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .liquidGlassCard(radius: 16, tint: YBABTheme.bottle)
                        Button("Formula bottle") { bottleType = .formulaBottle }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .liquidGlassCard(radius: 16, tint: YBABTheme.bottle)
                    }
                    Text("Log a diaper").font(.headline).foregroundStyle(YBABTheme.ivory)
                    HStack {
                        ForEach(DiaperType.allCases) { t in
                            Button(t.label) { diaperType = t }
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .liquidGlassCard(radius: 16, tint: YBABTheme.diaper)
                        }
                    }
                    if let error = store.error { Text(error).foregroundStyle(YBABTheme.rose) }
                }
                .padding()
            }
            .background(YBABTheme.night.ignoresSafeArea())
            .navigationTitle(store.babyName)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
            }
            .refreshable { await store.refresh() }
            .sheet(item: $bottleType) { type in BottleSheet(type: type) }
            .sheet(item: $diaperType) { type in DiaperSheet(type: type) }
            .sheet(isPresented: $showPump) { PumpSheet() }
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }
}

struct BottleSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let type: FeedType
    @State private var amount = ""
    var body: some View {
        NavigationStack {
            Form {
                TextField(store.unit == .oz ? "Ounces" : "Millilitres", text: $amount).keyboardType(.decimalPad)
                Button("Save") {
                    let n = Double(amount) ?? 0
                    let ml = store.unit == .oz ? n * TrackerMath.mlPerOz : n
                    Task {
                        await store.saveFeed(type: type, startedAt: Date(), endedAt: nil, quantityMl: ml, notes: "")
                        dismiss()
                    }
                }
            }
            .navigationTitle(type.label)
        }
    }
}

struct DiaperSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let type: DiaperType
    @State private var notes = ""
    var body: some View {
        NavigationStack {
            Form {
                TextField("Notes (optional)", text: $notes)
                Button("Save") {
                    Task { await store.saveDiaper(type: type, changedAt: Date(), notes: notes); dismiss() }
                }
            }
            .navigationTitle("\(type.label) diaper")
        }
    }
}

struct PumpSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var left = ""
    @State private var right = ""
    @State private var total = ""
    @State private var notes = ""
    var body: some View {
        NavigationStack {
            Form {
                TextField(store.unit == .oz ? "Left oz" : "Left mL", text: $left).keyboardType(.decimalPad)
                TextField(store.unit == .oz ? "Right oz" : "Right mL", text: $right).keyboardType(.decimalPad)
                TextField(store.unit == .oz ? "Total oz" : "Total mL", text: $total).keyboardType(.decimalPad)
                TextField("Notes (optional)", text: $notes)
                Button("Save") {
                    let leftMl = ml(left)
                    let rightMl = ml(right)
                    let totalMl = ml(total) ?? ((leftMl ?? 0) + (rightMl ?? 0) == 0 ? nil : (leftMl ?? 0) + (rightMl ?? 0))
                    let start = store.activePumpStart ?? Date()
                    Task {
                        await store.savePump(startedAt: start, endedAt: Date(), leftMl: leftMl, rightMl: rightMl, totalMl: totalMl, notes: notes)
                        dismiss()
                    }
                }
            }
            .navigationTitle("Log pump")
        }
    }

    private func ml(_ raw: String) -> Double? {
        guard let n = Double(raw), n >= 0 else { return nil }
        return store.unit == .oz ? n * TrackerMath.mlPerOz : n
    }
}

enum ReportView: String, CaseIterable, Identifiable {
    case day = "Day", week = "Week", list = "List", summary = "Summary"
    var id: String { rawValue }
}

struct ReportsScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var view: ReportView = .day
    @State private var day = Date()
    @State private var showPump = true
    @State private var showFeeds = true
    @State private var showDiapers = true
    @State private var filterOpen = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        Picker("View", selection: $view) {
                            ForEach(ReportView.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        Button { filterOpen.toggle() } label: {
                            Image(systemName: "slider.horizontal.3")
                                .frame(width: 36, height: 36)
                        }
                        .liquidGlassPill()
                    }
                    if filterOpen {
                        HStack {
                            filterChip("Pump", $showPump)
                            filterChip("Bottle", $showFeeds)
                            filterChip("Diapers", $showDiapers)
                        }
                    }
                    if view != .list { weekStrip }
                    if view == .list {
                        listBody
                    } else {
                        summaryCards(aggregate: view != .day)
                        if view == .day { dayTimeline }
                    }
                }
                .padding()
            }
            .background(YBABTheme.night.ignoresSafeArea())
            .navigationTitle("Reports")
            .refreshable { await store.refresh() }
        }
    }

    private var weekStrip: some View {
        let days = weekDays(containing: day)
        return HStack(alignment: .bottom, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(day.formatted(.dateTime.month(.abbreviated))).font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mist)
                Text(day.formatted(.dateTime.year())).font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mist)
            }
            .frame(width: 44, alignment: .leading)
            HStack {
                ForEach(days, id: \.self) { d in
                    let on = Calendar.current.isDate(d, inSameDayAs: day)
                    Button {
                        day = d
                    } label: {
                        VStack(spacing: 4) {
                            Text(d.formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundStyle(YBABTheme.mist)
                            Text("\(Calendar.current.component(.day, from: d))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(on ? YBABTheme.night : YBABTheme.ivory)
                                .frame(width: 32, height: 32)
                                .background(on ? Color.white : Color.clear)
                                .clipShape(Circle())
                                .shadow(color: on ? Color.white.opacity(0.45) : .clear, radius: 8)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    @ViewBuilder
    private func summaryCards(aggregate: Bool) -> some View {
        let stats = aggregate ? weekStats : dayStats
        if showPump {
            AccentGlassCard(accent: YBABTheme.pump) {
                VStack(spacing: 0) {
                    metricRow("Pump volume", TrackerMath.displayQuantity(stats.pumpMl, unit: store.unit))
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("Number of sessions", "\(stats.pumpCount)")
                }
            }
        }
        if showFeeds {
            AccentGlassCard(accent: YBABTheme.bottle) {
                VStack(spacing: 0) {
                    metricRow("Bottle", TrackerMath.displayQuantity(stats.bottleMl, unit: store.unit))
                    Text("Breast milk \(TrackerMath.displayQuantity(stats.breastMl, unit: store.unit)) · Formula \(TrackerMath.displayQuantity(stats.formulaMl, unit: store.unit))")
                        .font(.caption).foregroundStyle(YBABTheme.mist)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 8)
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("Number of sessions", "\(stats.bottleCount)")
                    if stats.nursingCount > 0 {
                        Divider().overlay(Color.white.opacity(0.12))
                        metricRow("Nursing", "\(stats.nursingCount) · \(TrackerMath.formatDuration(stats.nursingSeconds))")
                    }
                }
            }
        }
        if showDiapers {
            AccentGlassCard(accent: YBABTheme.diaper) {
                VStack(spacing: 0) {
                    metricRow("Pee", "\(stats.wet)")
                    if stats.dirty > 0 {
                        Divider().overlay(Color.white.opacity(0.12))
                        metricRow("Dirty", "\(stats.dirty)")
                    }
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("Mixed", "\(stats.mixed)")
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("Total", "\(stats.diaperCount)", bold: true)
                }
            }
        }
    }

    private var dayTimeline: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                .font(.headline).foregroundStyle(YBABTheme.ivory)
            VStack(alignment: .leading, spacing: 10) {
                ForEach([0, 4, 8, 12, 16, 20], id: \.self) { hour in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(hourLabel(hour)).font(.caption2).foregroundStyle(YBABTheme.mist)
                        if showPump {
                            ForEach(dayPumps.filter { Calendar.current.component(.hour, from: $0.startedAt) >= hour && Calendar.current.component(.hour, from: $0.startedAt) < hour + 4 }) { p in
                                Text("Pump")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(YBABTheme.night)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(YBABTheme.pump)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                        }
                        if showFeeds {
                            ForEach(dayFeeds.filter { Calendar.current.component(.hour, from: $0.startedAt) >= hour && Calendar.current.component(.hour, from: $0.startedAt) < hour + 4 }) { f in
                                Text(f.feedType.isBottle ? "Bottle" : "Nurse")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(YBABTheme.night)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(f.feedType.isBottle ? YBABTheme.bottle : YBABTheme.lavender)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                        }
                    }
                    Divider().overlay(Color.white.opacity(0.08))
                }
            }
            .liquidGlassCard()
        }
    }

    private var listBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            if showPump {
                ForEach(store.pumps) { p in
                    VStack(alignment: .leading) {
                        Text(TrackerMath.pumpDetail(for: p, unit: store.unit)).foregroundStyle(YBABTheme.ivory)
                        Text(p.startedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                    .liquidGlassCard()
                    .contextMenu { Button("Delete", role: .destructive) { Task { await store.deletePump(p.id) } } }
                }
            }
            if showFeeds {
                ForEach(store.feeds) { f in
                    VStack(alignment: .leading) {
                        Text(TrackerMath.detail(for: f, unit: store.unit)).foregroundStyle(YBABTheme.ivory)
                        Text(f.startedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                    .liquidGlassCard()
                    .contextMenu { Button("Delete", role: .destructive) { Task { await store.deleteFeed(f.id) } } }
                }
            }
            if showDiapers {
                ForEach(store.diapers) { d in
                    VStack(alignment: .leading) {
                        Text("\(d.diaperType.label) diaper").foregroundStyle(YBABTheme.ivory)
                        Text(d.changedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                    .liquidGlassCard()
                    .contextMenu { Button("Delete", role: .destructive) { Task { await store.deleteDiaper(d.id) } } }
                }
            }
        }
    }

    private func metricRow(_ label: String, _ value: String, bold: Bool = false) -> some View {
        HStack {
            Text(label).font(bold ? .headline : .body).foregroundStyle(YBABTheme.ivory)
            Spacer()
            Text(value).font(bold ? .headline : .body.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
        }
        .padding(.vertical, 8)
    }

    private func filterChip(_ title: String, _ flag: Binding<Bool>) -> some View {
        Button(title) { flag.wrappedValue.toggle() }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .foregroundStyle(flag.wrappedValue ? YBABTheme.night : YBABTheme.ivory)
            .background(flag.wrappedValue ? Color.white : Color.white.opacity(0.08))
            .clipShape(Capsule())
    }

    private var dayFeeds: [FeedLog] { store.feeds.filter { Calendar.current.isDate($0.startedAt, inSameDayAs: day) } }
    private var dayDiapers: [DiaperLog] { store.diapers.filter { Calendar.current.isDate($0.changedAt, inSameDayAs: day) } }
    private var dayPumps: [PumpLog] { store.pumps.filter { Calendar.current.isDate($0.startedAt, inSameDayAs: day) } }

    private var dayStats: DayStats { stats(feeds: dayFeeds, diapers: dayDiapers, pumps: dayPumps) }
    private var weekStats: DayStats {
        let start = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: day)) ?? day
        return stats(
            feeds: store.feeds.filter { $0.startedAt >= start && $0.startedAt < Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: day))! },
            diapers: store.diapers.filter { $0.changedAt >= start && $0.changedAt < Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: day))! },
            pumps: store.pumps.filter { $0.startedAt >= start && $0.startedAt < Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: day))! }
        )
    }

    private func stats(feeds: [FeedLog], diapers: [DiaperLog], pumps: [PumpLog]) -> DayStats {
        DayStats(
            pumpMl: pumps.map(\.resolvedTotalMl).reduce(0, +),
            pumpCount: pumps.count,
            bottleMl: feeds.filter(\.feedType.isBottle).compactMap(\.quantityMl).reduce(0, +),
            breastMl: feeds.filter { $0.feedType == .breastMilkBottle }.compactMap(\.quantityMl).reduce(0, +),
            formulaMl: feeds.filter { $0.feedType == .formulaBottle }.compactMap(\.quantityMl).reduce(0, +),
            bottleCount: feeds.filter(\.feedType.isBottle).count,
            nursingCount: feeds.filter(\.feedType.isNursing).count,
            nursingSeconds: feeds.filter(\.feedType.isNursing).compactMap(\.durationSeconds).reduce(0, +),
            wet: diapers.filter { $0.diaperType == .wet }.count,
            dirty: diapers.filter { $0.diaperType == .dirty }.count,
            mixed: diapers.filter { $0.diaperType == .mixed }.count,
            diaperCount: diapers.count
        )
    }

    private func weekDays(containing date: Date) -> [Date] {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)) ?? date
        // Force Sunday-start to match the web strip.
        let weekday = cal.component(.weekday, from: date) // 1 = Sunday
        let sunday = cal.date(byAdding: .day, value: -(weekday - 1), to: cal.startOfDay(for: date)) ?? start
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: sunday) }
    }

    private func hourLabel(_ hour: Int) -> String {
        if hour == 0 { return "12am" }
        if hour < 12 { return "\(hour)am" }
        if hour == 12 { return "12pm" }
        return "\(hour - 12)pm"
    }
}

private struct DayStats {
    var pumpMl: Double
    var pumpCount: Int
    var bottleMl: Double
    var breastMl: Double
    var formulaMl: Double
    var bottleCount: Int
    var nursingCount: Int
    var nursingSeconds: Int
    var wet: Int
    var dirty: Int
    var mixed: Int
    var diaperCount: Int
}

struct DevelopmentScreen: View {
    var body: some View {
        NavigationStack {
            WebView(url: URL(string: SupabaseConfig.siteURL)!)
                .navigationTitle("Development")
                .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct WebView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView { WKWebView() }
    func updateUIView(_ view: WKWebView, context: Context) {
        if view.url == nil { view.load(URLRequest(url: url)) }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var live: LiveActivityManager
    @Environment(\.dismiss) var dismiss
    @State private var url = SupabaseConfig.url
    @State private var key = SupabaseConfig.anonKey
    @State private var invite: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Supabase") {
                    TextField("Project URL", text: $url).textInputAutocapitalization(.never)
                    TextField("Anon / publishable key", text: $key).textInputAutocapitalization(.never)
                    Button("Save configuration") { SupabaseConfig.save(url: url, anonKey: key) }
                    Text("Use the same public URL and anon key as the web app. Never paste the service-role key.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Live Activities") {
                    Toggle("Show time since last feed", isOn: $live.enabled)
                        .onChange(of: live.enabled) { _, on in
                            Task {
                                if on { await store.refreshLiveActivity() } else { await live.endAll() }
                            }
                        }
                    Button("Start Live Activity") {
                        Task { await live.startManual(babyName: store.babyName, lastFeed: store.lastFeed, unit: store.unit) }
                    }
                    Button("End Live Activity", role: .destructive) { Task { await live.endAll() } }
                    Text("The Lock Screen timer uses SwiftUI’s built-in ticking clock, so it keeps counting without push notifications or a paid Apple Developer account.")
                        .font(.footnote)
                }
                Section("Family sharing") {
                    Button("Create invitation link") {
                        Task { invite = await store.createInvite() }
                    }
                    if let invite { Text(invite).font(.footnote).textSelection(.enabled) }
                    Text("Your partner can open the link on the web, or paste the token on the Join screen in this app.")
                        .font(.footnote)
                }
                if store.session != nil {
                    Button("Sign out", role: .destructive) { store.signOut(); dismiss() }
                }
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }
}
