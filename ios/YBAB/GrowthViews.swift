import Charts
import SwiftUI

struct GrowthTrackerCard: View {
    @EnvironmentObject var store: AppStore
    @Binding var showLogger: Bool
    @Binding var showCharts: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("WHO Growth").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Log weight, length, and head circumference. Charts use WHO 0–24 month percentiles. Educational only — not medical advice.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            HStack {
                Button("Log measurement") { showLogger = true }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .liquidGlassCard(radius: 16, tint: YBABTheme.growth)
                Button("Growth charts") { showCharts = true }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .liquidGlassCard(radius: 16, tint: YBABTheme.growth)
            }
            if let last = store.growth.sorted(by: { $0.measuredAt > $1.measuredAt }).first {
                Text("Last · \(GrowthMath.detail(for: last, weightUnit: store.weightUnit, lengthUnit: store.lengthUnit))")
                    .font(.caption).foregroundStyle(YBABTheme.mist)
            }
        }
        .liquidGlassCard(tint: YBABTheme.growth)
    }
}

struct GrowthLogSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var measuredAt = Date()
    @State private var kgText = ""
    @State private var lbText = ""
    @State private var ozText = ""
    @State private var lengthText = ""
    @State private var headText = ""
    @State private var notes = ""

    private var weightKg: Double? {
        if store.weightUnit == .kg {
            return Double(kgText.replacingOccurrences(of: ",", with: "."))
        }
        let lb = Int(lbText) ?? 0
        let oz = Double(ozText.replacingOccurrences(of: ",", with: ".")) ?? 0
        if lb == 0 && oz == 0 { return nil }
        return GrowthMath.kilograms(lb: lb, oz: oz)
    }

    private var lengthCm: Double? {
        guard let value = Double(lengthText.replacingOccurrences(of: ",", with: ".")), value > 0 else { return nil }
        return GrowthMath.cm(from: value, unit: store.lengthUnit)
    }

    private var headCm: Double? {
        guard let value = Double(headText.replacingOccurrences(of: ",", with: ".")), value > 0 else { return nil }
        return GrowthMath.cm(from: value, unit: store.lengthUnit)
    }

    private var canSave: Bool { weightKg != nil || lengthCm != nil || headCm != nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    DatePicker("Measured", selection: $measuredAt)
                    Picker("Weight unit", selection: Binding(get: { store.weightUnit }, set: { store.setWeightUnit($0) })) {
                        Text("kg").tag(WeightUnit.kg)
                        Text("lb/oz").tag(WeightUnit.lbOz)
                    }
                    .pickerStyle(.segmented)
                    if store.weightUnit == .kg {
                        field("Weight (kg)", text: $kgText)
                    } else {
                        HStack {
                            field("lb", text: $lbText)
                            field("oz", text: $ozText)
                        }
                    }
                    Picker("Length unit", selection: Binding(get: { store.lengthUnit }, set: { store.setLengthUnit($0) })) {
                        Text("cm").tag(LengthUnit.cm)
                        Text("in").tag(LengthUnit.inches)
                    }
                    .pickerStyle(.segmented)
                    field("Length / height (\(store.lengthUnit.label))", text: $lengthText)
                    field("Head circumference (\(store.lengthUnit.label))", text: $headText)
                    field("Notes (optional)", text: $notes)
                    Button("Save measurement") {
                        Task {
                            await store.saveGrowth(
                                measuredAt: measuredAt,
                                weightKg: weightKg,
                                lengthCm: lengthCm,
                                headCm: headCm,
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
            .navigationTitle("Log growth")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text)
            .keyboardType(.decimalPad)
            .padding(12)
            .foregroundStyle(YBABTheme.ivory)
            .liquidGlassCard(radius: 16)
    }
}

struct GrowthChartsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var metric: GrowthMetric = .weight

    var body: some View {
        NavigationStack {
            AdaptiveWidthReader { wide, _ in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Picker("Chart", selection: $metric) {
                            ForEach(GrowthMetric.allCases) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        Picker("WHO reference", selection: Binding(get: { store.growthSex }, set: { store.setGrowthSex($0) })) {
                            ForEach(GrowthSex.allCases) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        Text("WHO Child Growth Standards, 0–24 months. Neutral averages the boy and girl curves. Educational only — not medical advice.")
                            .font(.caption).foregroundStyle(YBABTheme.mist)
                        if wide {
                            HStack(alignment: .top, spacing: 16) {
                                chartCard.frame(maxWidth: .infinity)
                                latestCard.frame(maxWidth: .infinity)
                            }
                        } else {
                            chartCard
                            latestCard
                        }
                        history
                    }
                    .padding()
                }
            }
            .ybabScreen()
            .navigationTitle("Growth charts")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }

    private var chartCard: some View {
        let curve = GrowthMath.curve(metric: metric, sex: store.growthSex)
        return VStack(alignment: .leading, spacing: 8) {
            Text("\(metric.label) · WHO percentiles").font(.headline).foregroundStyle(YBABTheme.ivory)
            Chart {
                ForEach(curve) { point in
                    AreaMark(
                        x: .value("Month", point.month),
                        yStart: .value("3rd", display(point.p3)),
                        yEnd: .value("97th", display(point.p97))
                    )
                    .foregroundStyle(YBABTheme.growth.opacity(0.18))
                    LineMark(x: .value("Month", point.month), y: .value("15th", display(point.p15)))
                        .foregroundStyle(YBABTheme.mist.opacity(0.7))
                    LineMark(x: .value("Month", point.month), y: .value("50th", display(point.p50)))
                        .foregroundStyle(YBABTheme.honey)
                    LineMark(x: .value("Month", point.month), y: .value("85th", display(point.p85)))
                        .foregroundStyle(YBABTheme.mist.opacity(0.7))
                }
                ForEach(babyPoints) { point in
                    PointMark(x: .value("Age", point.ageMonths), y: .value(metric.label, point.displayValue))
                        .foregroundStyle(YBABTheme.ivory)
                        .symbolSize(70)
                    LineMark(x: .value("Age", point.ageMonths), y: .value(metric.label, point.displayValue))
                        .foregroundStyle(YBABTheme.growth)
                }
            }
            .chartXScale(domain: 0...24)
            .chartXAxisLabel("Age (months)")
            .chartYAxisLabel(yLabel)
            .frame(height: 260)
            HStack {
                legend("3rd–97th", YBABTheme.growth)
                legend("50th", YBABTheme.honey)
                legend("Baby", YBABTheme.ivory)
            }
            .font(.caption2)
        }
        .liquidGlassCard(tint: YBABTheme.growth)
    }

    private var latestCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Latest percentiles").font(.headline).foregroundStyle(YBABTheme.ivory)
            if let latest = store.growth.sorted(by: { $0.measuredAt > $1.measuredAt }).first {
                percentileRow(.weight, latest.weightKg, latest.measuredAt)
                percentileRow(.length, latest.lengthCm, latest.measuredAt)
                percentileRow(.head, latest.headCm, latest.measuredAt)
            } else {
                Text("Log a measurement to estimate WHO percentiles.")
                    .font(.caption).foregroundStyle(YBABTheme.mist)
            }
        }
        .liquidGlassCard()
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Measurements").font(.headline).foregroundStyle(YBABTheme.ivory)
            ForEach(store.growth.sorted { $0.measuredAt > $1.measuredAt }) { log in
                VStack(alignment: .leading) {
                    Text(GrowthMath.detail(for: log, weightUnit: store.weightUnit, lengthUnit: store.lengthUnit))
                        .foregroundStyle(YBABTheme.ivory)
                    Text(log.measuredAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                }
                .liquidGlassCard()
                .contextMenu { Button("Delete", role: .destructive) { Task { await store.deleteGrowth(log.id) } } }
            }
        }
    }

    private var babyPoints: [BabyGrowthPoint] {
        guard let baby = store.baby else { return [] }
        return store.growth.compactMap { log in
            guard let value = canonical(log) else { return nil }
            let age = GrowthMath.ageMonths(
                dateOfBirth: baby.dateOfBirth,
                on: log.measuredAt,
                dueDate: baby.dueDate,
                useCorrected: baby.useCorrectedAge
            )
            return BabyGrowthPoint(id: log.id, ageMonths: age, displayValue: display(value))
        }
        .sorted { $0.ageMonths < $1.ageMonths }
    }

    private func canonical(_ log: GrowthLog) -> Double? {
        switch metric {
        case .weight: return log.weightKg
        case .length: return log.lengthCm
        case .head: return log.headCm
        }
    }

    private func display(_ canonical: Double) -> Double {
        switch metric {
        case .weight:
            return store.weightUnit == .kg ? canonical : canonical / GrowthMath.kgPerLb
        case .length, .head:
            return store.lengthUnit == .cm ? canonical : GrowthMath.inches(fromCm: canonical)
        }
    }

    private var yLabel: String {
        switch metric {
        case .weight: return store.weightUnit == .kg ? "kg" : "lb"
        case .length, .head: return store.lengthUnit.label
        }
    }

    private func percentileRow(_ metric: GrowthMetric, _ value: Double?, _ date: Date) -> some View {
        Group {
            if let value, let baby = store.baby {
                let age = GrowthMath.ageMonths(dateOfBirth: baby.dateOfBirth, on: date, dueDate: baby.dueDate, useCorrected: baby.useCorrectedAge)
                let result = GrowthMath.percentile(value: value, metric: metric, sex: store.growthSex, ageMonths: age)
                HStack {
                    Text(metric.label).foregroundStyle(YBABTheme.ivory)
                    Spacer()
                    Text("\(result.displayPercentile) · \(result.bandLabel)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(YBABTheme.growth)
                }
            }
        }
    }

    private func legend(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title).foregroundStyle(YBABTheme.mist)
        }
    }
}

private struct BabyGrowthPoint: Identifiable {
    var id: UUID
    var ageMonths: Double
    var displayValue: Double
}
