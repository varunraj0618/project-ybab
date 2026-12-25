import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case tracker, reports, develop, journal, family
    var id: String { rawValue }
    var title: String {
        switch self {
        case .tracker: return "Tracker"
        case .reports: return "Reports"
        case .develop: return "Develop"
        case .journal: return "Journal"
        case .family: return "Family"
        }
    }
    var icon: String {
        switch self {
        case .tracker: return "drop.fill"
        case .reports: return "chart.bar.fill"
        case .develop: return "book.fill"
        case .journal: return "book.closed.fill"
        case .family: return "person.2.fill"
        }
    }
}

struct MainTabView: View {
    @State private var tab: AppTab = .tracker

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .tracker: TodayTrackerView()
                case .reports: ReportsScreen()
                case .develop: DevelopScreen()
                case .journal: JournalScreen()
                case .family: FamilyScreen()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            FloatingTabBar(tab: $tab)
        }
        .ybabScreen()
        .tint(YBABTheme.lavender)
    }
}

struct FloatingTabBar: View {
    @Binding var tab: AppTab
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { item in
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                        Text(item.title).font(.caption2.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .foregroundStyle(tab == item ? YBABTheme.night : YBABTheme.mist)
                    .background(tab == item ? Color.white.opacity(0.92) : Color.clear)
                    .clipShape(Capsule())
                }
            }
        }
        .padding(6)
        .liquidGlassPill()
        .padding(.horizontal, sizeClass == .regular ? 48 : 16)
        .padding(.bottom, 10)
    }
}

struct TodayTrackerView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var live: LiveActivityManager
    @State private var bottleType: FeedType?
    @State private var diaperType: DiaperType?
    @State private var showPump = false
    @State private var showSolidMeal = false
    @State private var showFirstFoods = false
    @State private var showManualSleep = false
    @State private var showEndSleep = false
    @State private var showGrowthLog = false
    @State private var showGrowthCharts = false
    @State private var showManualActivity = false
    @State private var showHealth = false

    var body: some View {
        NavigationStack {
            AdaptiveWidthReader { wide, _ in
                ScrollView {
                    if wide {
                        HStack(alignment: .top, spacing: 16) {
                            VStack(alignment: .leading, spacing: 16) {
                                statusCard
                                WakeWindowCard()
                                logActions
                                SleepTrackerCard(showManual: $showManualSleep, showEndSheet: $showEndSleep)
                                ActivityTrackerCard(showManual: $showManualActivity)
                                GrowthTrackerCard(showLogger: $showGrowthLog, showCharts: $showGrowthCharts)
                                HealthTrackerCard(showHealth: $showHealth)
                                SolidsTrackerCard(showLogger: $showSolidMeal, showFirstFoods: $showFirstFoods)
                                AllergenTrackerCard()
                                SiriPresetsCard()
                            }
                            .frame(maxWidth: .infinity, alignment: .top)
                            VStack(alignment: .leading, spacing: 16) {
                                todayStats
                                recentActivity
                            }
                            .frame(maxWidth: .infinity, alignment: .top)
                        }
                        .padding()
                        .padding(.bottom, 88)
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            statusCard
                            WakeWindowCard()
                            logActions
                            SleepTrackerCard(showManual: $showManualSleep, showEndSheet: $showEndSleep)
                            ActivityTrackerCard(showManual: $showManualActivity)
                            GrowthTrackerCard(showLogger: $showGrowthLog, showCharts: $showGrowthCharts)
                            HealthTrackerCard(showHealth: $showHealth)
                            SolidsTrackerCard(showLogger: $showSolidMeal, showFirstFoods: $showFirstFoods)
                            AllergenTrackerCard()
                            SiriPresetsCard()
                            todayStats
                            recentActivity
                        }
                        .padding()
                        .padding(.bottom, 88)
                    }
                }
            }
            .ybabScreen()
            .navigationTitle(store.babyName)
            .refreshable { await store.refresh() }
            .sheet(item: $bottleType) { type in BottleSheet(type: type) }
            .sheet(item: $diaperType) { type in DiaperSheet(type: type) }
            .sheet(isPresented: $showPump) { PumpSheet() }
            .sheet(isPresented: $showSolidMeal) { SolidMealSheet() }
            .sheet(isPresented: $showFirstFoods) { FirstFoodsView() }
            .sheet(isPresented: $showManualSleep) { ManualSleepSheet() }
            .sheet(isPresented: $showEndSleep) { EndSleepSheet() }
            .sheet(isPresented: $showGrowthLog) { GrowthLogSheet() }
            .sheet(isPresented: $showGrowthCharts) { GrowthChartsView() }
            .sheet(isPresented: $showManualActivity) { ManualActivitySheet() }
            .sheet(isPresented: $showHealth) { HealthLogSheet() }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if store.isDemo {
                Text("Little Bean Demo Mode · fictional sample family").font(.caption).foregroundStyle(YBABTheme.honey)
            }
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
    }

    private var logActions: some View {
        VStack(alignment: .leading, spacing: 12) {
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
    }

    private var todayStats: some View {
        let todayFeeds = store.feeds.filter { Calendar.current.isDateInToday($0.startedAt) }
        let todayDiapers = store.diapers.filter { Calendar.current.isDateInToday($0.changedAt) }
        let todayPumps = store.pumps.filter { Calendar.current.isDateInToday($0.startedAt) }
        let todaySolids = store.solids.filter { Calendar.current.isDateInToday($0.loggedAt) }
        let todaySleeps = store.sleeps.filter { SleepMath.overlapsDay($0, day: Date()) && $0.endedAt != nil }
        let sleepSummary = SleepMath.summary(logs: todaySleeps)
        let solidsSummary = SolidsMath.summary(logs: store.solids, newFoodsSince: Calendar.current.startOfDay(for: Date()))
        let todayActivities = store.activities.filter { Calendar.current.isDateInToday($0.startedAt) }
        let activitySummary = ActivityMath.summary(logs: todayActivities)
        let todayHealth = store.health.filter { Calendar.current.isDateInToday($0.loggedAt) }
        return VStack(alignment: .leading, spacing: 8) {
            Text("Today").font(.headline).foregroundStyle(YBABTheme.ivory)
            AccentGlassCard(accent: YBABTheme.pump) {
                metric("Pump sessions", "\(todayPumps.count)")
                metric("Pump volume", TrackerMath.displayQuantity(todayPumps.map(\.resolvedTotalMl).reduce(0, +), unit: store.unit))
            }
            AccentGlassCard(accent: YBABTheme.bottle) {
                metric("Feeds", "\(todayFeeds.count)")
                metric("Bottle volume", TrackerMath.displayQuantity(todayFeeds.filter(\.feedType.isBottle).compactMap(\.quantityMl).reduce(0, +), unit: store.unit))
            }
            AccentGlassCard(accent: YBABTheme.diaper) {
                metric("Diapers", "\(todayDiapers.count)")
            }
            AccentGlassCard(accent: YBABTheme.sleep) {
                metric("Total sleep", SleepMath.formatMinutes(sleepSummary.totalMinutes))
                metric("Naps", "\(sleepSummary.napCount)")
                metric("Longest stretch", SleepMath.formatMinutes(sleepSummary.longestStretchMinutes))
            }
            AccentGlassCard(accent: YBABTheme.solids) {
                metric("Meals logged", "\(todaySolids.count)")
                metric("New foods tried", "\(solidsSummary.newFoodsTried)")
                metric("Loved", "\(solidsSummary.lovedCount)")
            }
            AccentGlassCard(accent: YBABTheme.activity) {
                metric("Tummy time", ActivityMath.formatMinutes(activitySummary.tummyMinutes))
                metric("Activities", "\(activitySummary.sessionCount)")
            }
            AccentGlassCard(accent: YBABTheme.health) {
                metric("Health logs", "\(todayHealth.count)")
            }
        }
    }

    private var recentActivity: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent activity").font(.headline).foregroundStyle(YBABTheme.ivory)
            ForEach(store.feeds.prefix(4)) { feed in
                Text(TrackerMath.detail(for: feed, unit: store.unit)).foregroundStyle(YBABTheme.ivory).liquidGlassCard()
            }
            ForEach(store.diapers.prefix(3)) { diaper in
                Text("\(diaper.diaperType.label) diaper").foregroundStyle(YBABTheme.ivory).liquidGlassCard()
            }
            ForEach(store.sleeps.prefix(3)) { sleep in
                Text(SleepMath.detail(for: sleep)).foregroundStyle(YBABTheme.ivory).liquidGlassCard()
            }
            ForEach(store.solids.prefix(3)) { solid in
                Text(SolidsMath.detail(for: solid)).foregroundStyle(YBABTheme.ivory).liquidGlassCard()
            }
            ForEach(store.activities.prefix(3)) { activity in
                Text(ActivityMath.detail(for: activity)).foregroundStyle(YBABTheme.ivory).liquidGlassCard()
            }
        }
    }

    private func metric(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(YBABTheme.ivory)
            Spacer()
            Text(value).fontWeight(.semibold).foregroundStyle(YBABTheme.ivory)
        }
        .padding(.vertical, 6)
    }
}

struct BottleSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let type: FeedType
    @State private var amountMl = 0.0

    private var presets: [Double] { VolumeEntryMath.configuredPresets(unit: store.unit) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Choose a preset or slide to the bottle amount.")
                        .font(.subheadline)
                        .foregroundStyle(YBABTheme.mist)
                    MilkVolumePicker(amountMl: $amountMl, unit: store.unit, tint: YBABTheme.bottle, presets: presets)
                    Button("Save") {
                        Task {
                            await store.saveFeed(type: type, startedAt: Date(), endedAt: nil, quantityMl: amountMl, notes: "")
                            dismiss()
                        }
                    }
                    .buttonStyle(PrimaryButton())
                    .disabled(amountMl <= 0)
                }
                .padding()
            }
            .ybabScreen()
            .navigationTitle(type.label)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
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

private enum PumpVolumeField: String, CaseIterable, Identifiable {
    case total, left, right
    var id: String { rawValue }
    var label: String {
        switch self {
        case .total: return "Total"
        case .left: return "Left"
        case .right: return "Right"
        }
    }
}

struct PumpSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var field: PumpVolumeField = .total
    @State private var leftMl = 0.0
    @State private var rightMl = 0.0
    @State private var totalMl = 0.0
    @State private var notes = ""

    private var presets: [Double] { VolumeEntryMath.configuredPresets(unit: store.unit) }
    private var canSave: Bool { leftMl > 0 || rightMl > 0 || totalMl > 0 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Set left, right, or total with a preset or the slider.")
                        .font(.subheadline)
                        .foregroundStyle(YBABTheme.mist)
                    pumpSummary
                    Picker("Volume", selection: $field) {
                        ForEach(PumpVolumeField.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    MilkVolumePicker(amountMl: selectedAmount, unit: store.unit, tint: YBABTheme.pump, presets: presets)
                    TextField("Notes (optional)", text: $notes)
                        .padding(12)
                        .foregroundStyle(YBABTheme.ivory)
                        .liquidGlassCard(radius: 16)
                    Button("Save") {
                        let start = store.activePumpStart ?? Date()
                        let resolvedTotal = totalMl > 0 ? totalMl : ((leftMl + rightMl) == 0 ? nil : leftMl + rightMl)
                        Task {
                            await store.savePump(
                                startedAt: start,
                                endedAt: Date(),
                                leftMl: leftMl > 0 ? leftMl : nil,
                                rightMl: rightMl > 0 ? rightMl : nil,
                                totalMl: resolvedTotal,
                                notes: notes
                            )
                            dismiss()
                        }
                    }
                    .buttonStyle(PrimaryButton())
                    .disabled(!canSave)
                }
                .padding()
            }
            .ybabScreen()
            .navigationTitle("Log pump")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .onChange(of: leftMl) { _, _ in syncTotalFromSides() }
        .onChange(of: rightMl) { _, _ in syncTotalFromSides() }
    }

    private var selectedAmount: Binding<Double> {
        switch field {
        case .total: return $totalMl
        case .left: return $leftMl
        case .right: return $rightMl
        }
    }

    private var pumpSummary: some View {
        HStack(spacing: 8) {
            summaryChip("Left", leftMl)
            summaryChip("Right", rightMl)
            summaryChip("Total", totalMl)
        }
        .liquidGlassCard(tint: YBABTheme.pump)
    }

    private func summaryChip(_ title: String, _ ml: Double) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption).foregroundStyle(YBABTheme.mist)
            Text(TrackerMath.displayQuantity(ml, unit: store.unit))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(YBABTheme.ivory)
        }
        .frame(maxWidth: .infinity)
    }

    private func syncTotalFromSides() {
        guard field != .total else { return }
        totalMl = leftMl + rightMl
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
    @State private var showSleep = true
    @State private var showSolids = true
    @State private var showActivities = true
    @State private var showGrowthCharts = false
    @State private var filterOpen = false

    var body: some View {
        NavigationStack {
            AdaptiveWidthReader { wide, _ in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 8) {
                            Picker("View", selection: $view) {
                                ForEach(ReportView.allCases) { Text($0.rawValue).tag($0) }
                            }
                            .pickerStyle(.segmented)
                            Button { filterOpen.toggle() } label: {
                                Image(systemName: "slider.horizontal.3").frame(width: 36, height: 36)
                            }
                            .liquidGlassPill()
                        }
                        if filterOpen {
                            HStack {
                                filterChip("Pump", $showPump)
                                filterChip("Bottle", $showFeeds)
                                filterChip("Diapers", $showDiapers)
                                filterChip("Sleep", $showSleep)
                                filterChip("Solids", $showSolids)
                                filterChip("Play", $showActivities)
                            }
                        }
                        if view != .list { weekStrip }
                        if view == .list {
                            listBody
                        } else if wide && view == .day {
                            HStack(alignment: .top, spacing: 16) {
                                VStack(alignment: .leading, spacing: 12) { summaryCards(aggregate: false) }
                                    .frame(maxWidth: .infinity, alignment: .top)
                                dayTimeline.frame(maxWidth: .infinity, alignment: .top)
                            }
                        } else {
                            summaryCards(aggregate: view != .day)
                            if view == .day { dayTimeline }
                        }
                    }
                    .padding()
                    .padding(.bottom, 88)
                }
            }
            .ybabScreen()
            .navigationTitle("Reports")
            .refreshable { await store.refresh() }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Growth") { showGrowthCharts = true }
                }
            }
            .sheet(isPresented: $showGrowthCharts) { GrowthChartsView() }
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
                    Button { day = d } label: {
                        VStack(spacing: 4) {
                            Text(d.formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundStyle(YBABTheme.mist)
                            Text("\(Calendar.current.component(.day, from: d))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(on ? YBABTheme.night : YBABTheme.ivory)
                                .frame(width: 32, height: 32)
                                .background(on ? Color.white : Color.clear)
                                .clipShape(Circle())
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
        if showSleep {
            AccentGlassCard(accent: YBABTheme.sleep) {
                VStack(spacing: 0) {
                    metricRow("Total sleep", SleepMath.formatMinutes(stats.sleepMinutes))
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("Nap count", "\(stats.napCount)")
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("Longest stretch", SleepMath.formatMinutes(stats.longestSleepMinutes))
                }
            }
        }
        if showSolids {
            AccentGlassCard(accent: YBABTheme.solids) {
                VStack(spacing: 0) {
                    metricRow("Meals logged", "\(stats.solidMeals)")
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("New foods tried", "\(stats.newFoods)")
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("Loved count", "\(stats.lovedFoods)")
                }
            }
        }
        if showActivities {
            AccentGlassCard(accent: YBABTheme.activity) {
                VStack(spacing: 0) {
                    metricRow("Tummy time", ActivityMath.formatMinutes(stats.tummyMinutes))
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("Tummy sessions", "\(stats.tummyCount)")
                    Divider().overlay(Color.white.opacity(0.12))
                    metricRow("All activities", "\(stats.activityCount) · \(ActivityMath.formatMinutes(stats.activityMinutes))")
                }
            }
        }
        if let latest = store.growth.sorted(by: { $0.measuredAt > $1.measuredAt }).first {
            AccentGlassCard(accent: YBABTheme.growth) {
                VStack(alignment: .leading, spacing: 8) {
                    metricRow("Latest growth", GrowthMath.detail(for: latest, weightUnit: store.weightUnit, lengthUnit: store.lengthUnit))
                    Button("Open WHO growth charts") { showGrowthCharts = true }
                        .font(.caption.weight(.semibold))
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
                            ForEach(dayPumps.filter { Calendar.current.component(.hour, from: $0.startedAt) >= hour && Calendar.current.component(.hour, from: $0.startedAt) < hour + 4 }) { _ in
                                timelineBar("Pump", YBABTheme.pump)
                            }
                        }
                        if showFeeds {
                            ForEach(dayFeeds.filter { Calendar.current.component(.hour, from: $0.startedAt) >= hour && Calendar.current.component(.hour, from: $0.startedAt) < hour + 4 }) { f in
                                timelineBar(f.feedType.isBottle ? "Bottle" : "Nurse", f.feedType.isBottle ? YBABTheme.bottle : YBABTheme.lavender)
                            }
                        }
                        if showSleep {
                            ForEach(daySleeps.filter { Calendar.current.component(.hour, from: $0.startedAt) >= hour && Calendar.current.component(.hour, from: $0.startedAt) < hour + 4 }) { sleep in
                                timelineBar(sleep.sleepType.shortLabel, YBABTheme.sleep)
                            }
                        }
                        if showSolids {
                            ForEach(daySolids.filter { Calendar.current.component(.hour, from: $0.loggedAt) >= hour && Calendar.current.component(.hour, from: $0.loggedAt) < hour + 4 }) { solid in
                                timelineBar(solid.foodName, YBABTheme.solids)
                            }
                        }
                        if showActivities {
                            ForEach(dayActivities.filter { Calendar.current.component(.hour, from: $0.startedAt) >= hour && Calendar.current.component(.hour, from: $0.startedAt) < hour + 4 }) { activity in
                                timelineBar(activity.activityType.shortLabel, YBABTheme.activity)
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
            if showSleep {
                ForEach(store.sleeps) { sleep in
                    VStack(alignment: .leading) {
                        Text(SleepMath.detail(for: sleep)).foregroundStyle(YBABTheme.ivory)
                        Text(sleep.startedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                    .liquidGlassCard()
                    .contextMenu { Button("Delete", role: .destructive) { Task { await store.deleteSleep(sleep.id) } } }
                }
            }
            if showSolids {
                ForEach(store.solids) { solid in
                    VStack(alignment: .leading) {
                        Text(SolidsMath.detail(for: solid)).foregroundStyle(YBABTheme.ivory)
                        Text(solid.loggedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                    .liquidGlassCard()
                    .contextMenu { Button("Delete", role: .destructive) { Task { await store.deleteSolid(solid.id) } } }
                }
            }
            if showActivities {
                ForEach(store.activities) { activity in
                    VStack(alignment: .leading) {
                        Text(ActivityMath.detail(for: activity)).foregroundStyle(YBABTheme.ivory)
                        Text(activity.startedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                    .liquidGlassCard()
                    .contextMenu { Button("Delete", role: .destructive) { Task { await store.deleteActivity(activity.id) } } }
                }
            }
        }
    }

    private func timelineBar(_ title: String, _ color: Color) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(YBABTheme.night)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: 6))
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
    private var daySleeps: [SleepLog] { store.sleeps.filter { SleepMath.overlapsDay($0, day: day) } }
    private var daySolids: [SolidLog] { store.solids.filter { Calendar.current.isDate($0.loggedAt, inSameDayAs: day) } }
    private var dayActivities: [ActivityLog] { store.activities.filter { ActivityMath.overlapsDay($0, day: day) } }
    private var dayStats: DayStats { stats(feeds: dayFeeds, diapers: dayDiapers, pumps: dayPumps, sleeps: daySleeps.filter { $0.endedAt != nil }, solids: daySolids, allSolids: store.solids, solidsSince: Calendar.current.startOfDay(for: day), activities: dayActivities) }
    private var weekStats: DayStats {
        let start = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: day)) ?? day
        let end = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: day)) ?? day
        return stats(
            feeds: store.feeds.filter { $0.startedAt >= start && $0.startedAt < end },
            diapers: store.diapers.filter { $0.changedAt >= start && $0.changedAt < end },
            pumps: store.pumps.filter { $0.startedAt >= start && $0.startedAt < end },
            sleeps: store.sleeps.filter { $0.startedAt >= start && $0.startedAt < end && $0.endedAt != nil },
            solids: store.solids.filter { $0.loggedAt >= start && $0.loggedAt < end },
            allSolids: store.solids,
            solidsSince: start,
            activities: store.activities.filter { $0.startedAt >= start && $0.startedAt < end }
        )
    }

    private func stats(feeds: [FeedLog], diapers: [DiaperLog], pumps: [PumpLog], sleeps: [SleepLog], solids: [SolidLog], allSolids: [SolidLog], solidsSince: Date, activities: [ActivityLog]) -> DayStats {
        let sleep = SleepMath.summary(logs: sleeps)
        let solid = SolidsMath.summary(logs: allSolids, newFoodsSince: solidsSince)
        let play = ActivityMath.summary(logs: activities)
        return DayStats(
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
            diaperCount: diapers.count,
            sleepMinutes: sleep.totalMinutes,
            napCount: sleep.napCount,
            longestSleepMinutes: sleep.longestStretchMinutes,
            solidMeals: solids.count,
            newFoods: solid.newFoodsTried,
            lovedFoods: solids.filter { $0.preference == .loved }.count,
            tummyMinutes: play.tummyMinutes,
            tummyCount: play.tummyCount,
            activityMinutes: play.totalMinutes,
            activityCount: play.sessionCount
        )
    }

    private func weekDays(containing date: Date) -> [Date] {
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: date)
        let sunday = cal.date(byAdding: .day, value: -(weekday - 1), to: cal.startOfDay(for: date)) ?? date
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
    var sleepMinutes: Int
    var napCount: Int
    var longestSleepMinutes: Int
    var solidMeals: Int
    var newFoods: Int
    var lovedFoods: Int
    var tummyMinutes: Int
    var tummyCount: Int
    var activityMinutes: Int
    var activityCount: Int
}
