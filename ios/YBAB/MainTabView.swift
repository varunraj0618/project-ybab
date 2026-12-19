import SwiftUI
import WebKit

struct MainTabView: View {
    var body: some View {
        TabView {
            TodayTrackerView().tabItem { Label("Today", systemImage: "drop.fill") }
            TimelineScreen().tabItem { Label("Timeline", systemImage: "chart.bar.fill") }
            HistoryScreen().tabItem { Label("History", systemImage: "list.bullet") }
            SummaryScreen().tabItem { Label("Summary", systemImage: "chart.pie.fill") }
            DevelopmentScreen().tabItem { Label("Develop", systemImage: "book.fill") }
        }
        .tint(YBABTheme.lavender)
    }
}

struct TodayTrackerView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var live: LiveActivityManager
    @State private var bottleType: FeedType?
    @State private var diaperType: DiaperType?
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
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
                        Picker("Unit", selection: Binding(get: { store.unit }, set: { store.setUnit($0) })) {
                            Text("mL").tag(VolumeUnit.ml)
                            Text("oz").tag(VolumeUnit.oz)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 120)
                    }
                    if let start = store.activeFeedStart {
                        VStack(alignment: .leading) {
                            Text("Nursing \(store.activeFeedType?.label ?? "")").foregroundStyle(YBABTheme.lavender)
                            Text(start, style: .timer).font(.largeTitle.monospacedDigit()).foregroundStyle(YBABTheme.ivory)
                            Button("Save feed") { Task { await store.saveActiveNursing() } }.buttonStyle(PrimaryButton())
                        }
                        .padding().background(YBABTheme.glass).clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    Text("Log a feed").font(.headline).foregroundStyle(YBABTheme.ivory)
                    HStack {
                        ForEach([FeedType.breastNursingLeft, .breastNursingRight, .breastNursingBoth]) { t in
                            Button(t.label.replacingOccurrences(of: "Nursing · ", with: "")) { store.startNursing(t) }
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(YBABTheme.glass).clipShape(RoundedRectangle(cornerRadius: 16))
                                .disabled(store.activeFeedStart != nil)
                        }
                    }
                    HStack {
                        Button("Breast milk bottle") { bottleType = .breastMilkBottle }
                        Button("Formula bottle") { bottleType = .formulaBottle }
                    }
                    .buttonStyle(.bordered)
                    Text("Log a diaper").font(.headline).foregroundStyle(YBABTheme.ivory)
                    HStack {
                        ForEach(DiaperType.allCases) { t in
                            Button(t.label) { diaperType = t }
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(YBABTheme.glass).clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    if let error = store.error { Text(error).foregroundStyle(YBABTheme.rose) }
                }
                .padding()
            }
            .background(YBABTheme.night)
            .navigationTitle(store.babyName)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
            }
            .refreshable { await store.refresh() }
            .sheet(item: $bottleType) { type in BottleSheet(type: type) }
            .sheet(item: $diaperType) { type in DiaperSheet(type: type) }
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

struct TimelineScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var day = Date()
    var body: some View {
        NavigationStack {
            VStack {
                DatePicker("Day", selection: $day, displayedComponents: .date).datePickerStyle(.compact).padding()
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 16).fill(YBABTheme.glass)
                        ForEach(dayFeeds) { feed in
                            Capsule().fill(YBABTheme.lavender)
                                .frame(width: 8, height: 18)
                                .offset(x: x(feed.startedAt, width: geo.size.width), y: 18)
                        }
                        ForEach(dayDiapers) { d in
                            Circle().fill(YBABTheme.sky)
                                .frame(width: 10, height: 10)
                                .offset(x: x(d.changedAt, width: geo.size.width), y: 48)
                        }
                    }
                }
                .frame(height: 80)
                .padding()
                List {
                    ForEach(dayFeeds) { f in Text("\(f.startedAt.formatted(date: .omitted, time: .shortened)) · \(TrackerMath.detail(for: f, unit: store.unit))") }
                    ForEach(dayDiapers) { d in Text("\(d.changedAt.formatted(date: .omitted, time: .shortened)) · \(d.diaperType.label) diaper") }
                }
                .scrollContentBackground(.hidden)
            }
            .background(YBABTheme.night)
            .navigationTitle("Timeline")
            .refreshable { await store.refresh() }
        }
    }

    var dayFeeds: [FeedLog] { store.feeds.filter { Calendar.current.isDate($0.startedAt, inSameDayAs: day) }.sorted { $0.startedAt < $1.startedAt } }
    var dayDiapers: [DiaperLog] { store.diapers.filter { Calendar.current.isDate($0.changedAt, inSameDayAs: day) } }
    func x(_ date: Date, width: CGFloat) -> CGFloat {
        let mins = Calendar.current.component(.hour, from: date) * 60 + Calendar.current.component(.minute, from: date)
        return CGFloat(mins) / 1440 * max(width - 16, 1)
    }
}

struct HistoryScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var filter = 0
    var body: some View {
        NavigationStack {
            VStack {
                Picker("Filter", selection: $filter) {
                    Text("All").tag(0); Text("Feeds").tag(1); Text("Diapers").tag(2)
                }.pickerStyle(.segmented).padding()
                List {
                    if filter != 2 {
                        ForEach(store.feeds) { f in
                            VStack(alignment: .leading) {
                                Text(TrackerMath.detail(for: f, unit: store.unit)).foregroundStyle(YBABTheme.ivory)
                                Text(f.startedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                            }
                            .swipeActions { Button("Delete", role: .destructive) { Task { await store.deleteFeed(f.id) } } }
                        }
                    }
                    if filter != 1 {
                        ForEach(store.diapers) { d in
                            VStack(alignment: .leading) {
                                Text("\(d.diaperType.label) diaper").foregroundStyle(YBABTheme.ivory)
                                Text(d.changedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                            }
                            .swipeActions { Button("Delete", role: .destructive) { Task { await store.deleteDiaper(d.id) } } }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .background(YBABTheme.night)
            .navigationTitle("History")
            .refreshable { await store.refresh() }
        }
    }
}

struct SummaryScreen: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        NavigationStack {
            List {
                Section("Today") {
                    Text("Feeds: \(todayFeeds.count)")
                    Text("Bottled intake: \(TrackerMath.displayQuantity(todayMl, unit: store.unit))")
                    Text("Breast milk: \(TrackerMath.displayQuantity(todayBreast, unit: store.unit))")
                    Text("Formula: \(TrackerMath.displayQuantity(todayFormula, unit: store.unit))")
                    Text("Average gap: \(avgGap)")
                    Text("Diapers: \(todayDiapers.count) (W \(count(.wet)) · D \(count(.dirty)) · M \(count(.mixed)) · Dry \(count(.dry)))")
                }
                Section("Last 7 days") {
                    Text("Feeds: \(weekFeeds)")
                    Text("Diapers: \(weekDiapers)")
                }
            }
            .scrollContentBackground(.hidden)
            .background(YBABTheme.night)
            .navigationTitle("Summary")
            .refreshable { await store.refresh() }
        }
    }

    var todayFeeds: [FeedLog] { store.feeds.filter { Calendar.current.isDateInToday($0.startedAt) }.sorted { $0.startedAt < $1.startedAt } }
    var todayDiapers: [DiaperLog] { store.diapers.filter { Calendar.current.isDateInToday($0.changedAt) } }
    var todayBreast: Double { todayFeeds.filter { $0.feedType == .breastMilkBottle }.compactMap(\.quantityMl).reduce(0, +) }
    var todayFormula: Double { todayFeeds.filter { $0.feedType == .formulaBottle }.compactMap(\.quantityMl).reduce(0, +) }
    var todayMl: Double { todayBreast + todayFormula }
    var weekFeeds: Int { store.feeds.filter { $0.startedAt > Date().addingTimeInterval(-7 * 86400) }.count }
    var weekDiapers: Int { store.diapers.filter { $0.changedAt > Date().addingTimeInterval(-7 * 86400) }.count }
    func count(_ t: DiaperType) -> Int { todayDiapers.filter { $0.diaperType == t }.count }
    var avgGap: String {
        guard todayFeeds.count > 1 else { return "—" }
        var gaps: [Double] = []
        for i in 1..<todayFeeds.count { gaps.append(todayFeeds[i].startedAt.timeIntervalSince(todayFeeds[i - 1].startedAt) / 60) }
        return "\(Int(gaps.reduce(0, +) / Double(gaps.count))) min"
    }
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
