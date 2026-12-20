import SwiftUI

struct ActivityTrackerCard: View {
    @EnvironmentObject var store: AppStore
    @Binding var showManual: Bool

    var body: some View {
        let todayTummy = ActivityMath.tummyMinutesToday(store.activities)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Tummy Time & Activities").font(.headline).foregroundStyle(YBABTheme.ivory)
                Spacer()
                Text("\(todayTummy) / \(store.tummyGoalMinutes) min")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(YBABTheme.activity)
            }
            Text("Daily tummy time goal is a gentle target. Start with short sessions and stop if baby is upset.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            if let start = store.activeActivityStart, let type = store.activeActivityType {
                VStack(alignment: .leading, spacing: 8) {
                    Text(type.label).foregroundStyle(YBABTheme.activity)
                    Text(start, style: .timer).font(.largeTitle.monospacedDigit()).foregroundStyle(YBABTheme.ivory)
                    Button("Save \(type.label)") { Task { await store.endActivity(notes: "") } }
                        .buttonStyle(PrimaryButton())
                }
                .liquidGlassCard(tint: YBABTheme.activity)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(BabyActivityType.allCases) { type in
                        Button(type.label) { Task { await store.startActivity(type) } }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .liquidGlassCard(radius: 16, tint: YBABTheme.activity)
                    }
                }
                Button("Manual past activity") { showManual = true }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .liquidGlassCard(radius: 16, tint: YBABTheme.activity)
            }
            Stepper("Tummy goal \(store.tummyGoalMinutes) min", value: Binding(
                get: { store.tummyGoalMinutes },
                set: { store.setTummyGoal($0) }
            ), in: 5...60, step: 5)
            .foregroundStyle(YBABTheme.ivory)
        }
        .liquidGlassCard(tint: YBABTheme.activity)
    }
}

struct ManualActivitySheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var type: BabyActivityType = .tummyTime
    @State private var startedAt = Date().addingTimeInterval(-10 * 60)
    @State private var endedAt = Date()
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Activity", selection: $type) {
                        ForEach(BabyActivityType.allCases) { Text($0.label).tag($0) }
                    }
                    DatePicker("Started", selection: $startedAt)
                    DatePicker("Ended", selection: $endedAt)
                    TextField("Notes (optional)", text: $notes)
                        .padding(12)
                        .foregroundStyle(YBABTheme.ivory)
                        .liquidGlassCard(radius: 16)
                    Button("Save activity") {
                        Task {
                            await store.saveActivity(
                                type: type,
                                startedAt: startedAt,
                                endedAt: max(endedAt, startedAt),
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
            .navigationTitle("Log activity")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}
