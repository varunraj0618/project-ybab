import SwiftUI

struct WakeWindowCard: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        let prediction = store.napPrediction
        VStack(alignment: .leading, spacing: 8) {
            Text("Next Ideal Nap Window").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mist)
            Text(prediction.headline)
                .font(.title3.weight(.bold))
                .foregroundStyle(YBABTheme.ivory)
            Text(prediction.detail)
                .font(.caption).foregroundStyle(YBABTheme.sleep)
            Text("Free age-based wake windows from date of birth. Educational only — every baby is different.")
                .font(.caption2).foregroundStyle(YBABTheme.mist)
        }
        .liquidGlassCard(tint: YBABTheme.sleep)
    }
}

struct SleepTrackerCard: View {
    @EnvironmentObject var store: AppStore
    @Binding var showManual: Bool
    @Binding var showEndSheet: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sleep").font(.headline).foregroundStyle(YBABTheme.ivory)
            if let start = store.activeSleepStart {
                VStack(alignment: .leading, spacing: 8) {
                    Text(store.activeSleepType?.label ?? "Sleep").foregroundStyle(YBABTheme.sleep)
                    Text(start, style: .timer).font(.largeTitle.monospacedDigit()).foregroundStyle(YBABTheme.ivory)
                    Button("End sleep") { showEndSheet = true }.buttonStyle(PrimaryButton())
                }
                .liquidGlassCard(tint: YBABTheme.sleep)
            } else {
                HStack {
                    Button("Start nap") { Task { await store.startSleep(.nap) } }
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .liquidGlassCard(radius: 16, tint: YBABTheme.sleep)
                    Button("Start night") { Task { await store.startSleep(.night) } }
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .liquidGlassCard(radius: 16, tint: YBABTheme.sleep)
                }
                Button("Manual past sleep") { showManual = true }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .liquidGlassCard(radius: 16, tint: YBABTheme.sleep)
            }
            if let last = store.lastSleep, last.endedAt != nil {
                Text("Last sleep · \(SleepMath.detail(for: last))")
                    .font(.caption).foregroundStyle(YBABTheme.mist)
            }
        }
    }
}

struct EndSleepSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var location: SleepLocation?
    @State private var quality: SleepQuality?
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let start = store.activeSleepStart {
                        Text(start, style: .timer)
                            .font(.largeTitle.monospacedDigit())
                            .foregroundStyle(YBABTheme.ivory)
                    }
                    optionalPicker("Location", SleepLocation.allCases, selection: $location) { $0.label }
                    optionalPicker("Quality", SleepQuality.allCases, selection: $quality) { $0.label }
                    TextField("Notes (optional)", text: $notes)
                        .padding(12)
                        .foregroundStyle(YBABTheme.ivory)
                        .liquidGlassCard(radius: 16)
                    Button("Save sleep") {
                        Task {
                            await store.endSleep(location: location, quality: quality, notes: notes)
                            dismiss()
                        }
                    }
                    .buttonStyle(PrimaryButton())
                }
                .padding()
            }
            .ybabScreen()
            .navigationTitle("End sleep")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    private func optionalPicker<T: Hashable & Identifiable>(_ title: String, _ items: [T], selection: Binding<T?>, label: @escaping (T) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    Button("Skip") { selection.wrappedValue = nil }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .foregroundStyle(selection.wrappedValue == nil ? YBABTheme.night : YBABTheme.ivory)
                        .background(selection.wrappedValue == nil ? Color.white : Color.white.opacity(0.08))
                        .clipShape(Capsule())
                    ForEach(items) { item in
                        Button(label(item)) { selection.wrappedValue = item }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .foregroundStyle(selection.wrappedValue == item ? YBABTheme.night : YBABTheme.ivory)
                            .background(selection.wrappedValue == item ? Color.white : Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .liquidGlassCard()
    }
}

struct ManualSleepSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var type: SleepType = .nap
    @State private var startedAt = Date().addingTimeInterval(-45 * 60)
    @State private var endedAt = Date()
    @State private var location: SleepLocation?
    @State private var quality: SleepQuality?
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Type", selection: $type) {
                        ForEach(SleepType.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    DatePicker("Started", selection: $startedAt)
                    DatePicker("Ended", selection: $endedAt)
                    optionalPicker("Location", SleepLocation.allCases, selection: $location) { $0.label }
                    optionalPicker("Quality", SleepQuality.allCases, selection: $quality) { $0.label }
                    TextField("Notes (optional)", text: $notes)
                        .padding(12)
                        .foregroundStyle(YBABTheme.ivory)
                        .liquidGlassCard(radius: 16)
                    Button("Save sleep") {
                        Task {
                            await store.saveSleep(
                                startedAt: startedAt,
                                endedAt: max(endedAt, startedAt),
                                type: type,
                                location: location,
                                quality: quality,
                                notes: notes
                            )
                            dismiss()
                        }
                    }
                    .buttonStyle(PrimaryButton())
                    .disabled(endedAt < startedAt)
                }
                .padding()
            }
            .ybabScreen()
            .navigationTitle("Log past sleep")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    private func optionalPicker<T: Hashable & Identifiable>(_ title: String, _ items: [T], selection: Binding<T?>, label: @escaping (T) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    Button("Skip") { selection.wrappedValue = nil }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .foregroundStyle(selection.wrappedValue == nil ? YBABTheme.night : YBABTheme.ivory)
                        .background(selection.wrappedValue == nil ? Color.white : Color.white.opacity(0.08))
                        .clipShape(Capsule())
                    ForEach(items) { item in
                        Button(label(item)) { selection.wrappedValue = item }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .foregroundStyle(selection.wrappedValue == item ? YBABTheme.night : YBABTheme.ivory)
                            .background(selection.wrappedValue == item ? Color.white : Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .liquidGlassCard()
    }
}
