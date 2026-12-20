import SwiftUI

struct SiriPresetsCard: View {
    @EnvironmentObject var store: AppStore
    @State private var amounts: [String] = []
    @State private var milk: BottleMilkKind = FeedPresetStore.defaultMilkKind()
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Siri & Live Activity Presets").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Log bottles from the Lock Screen or Dynamic Island without opening Little Bean. Siri works hands-free with a free Apple ID — no extra entitlements.")
                .font(.caption).foregroundStyle(YBABTheme.mist)

            Picker("Default bottle", selection: $milk) {
                Text("Breast Milk").tag(BottleMilkKind.breastMilk)
                Text("Formula").tag(BottleMilkKind.formula)
            }
            .pickerStyle(.segmented)
            .onChange(of: milk) { _, next in
                FeedPresetStore.setDefaultMilkKind(next)
                Task { await store.refreshLiveActivity() }
            }

            Text("Quick presets (\(store.unit.shortLabel))").font(.subheadline.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
            ForEach(amounts.indices, id: \.self) { index in
                HStack {
                    Text("Preset \(index + 1)").foregroundStyle(YBABTheme.mist)
                    TextField(store.unit == .oz ? "oz" : "mL", text: $amounts[index])
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
            }
            HStack {
                if amounts.count < FeedPresetStore.maxPresets {
                    Button("Add preset") {
                        amounts.append(store.unit == .oz ? "5" : "150")
                    }
                }
                if amounts.count > FeedPresetStore.minPresets {
                    Button("Remove last") { amounts.removeLast() }
                }
                Spacer()
                Button("Save presets") { savePresets() }
                    .buttonStyle(PrimaryButton())
            }
            Button("Reset defaults") {
                FeedPresetStore.reset(unit: store.unit)
                hydrate()
                Task { await store.refreshLiveActivity() }
            }
            .font(.caption)

            Divider().overlay(Color.white.opacity(0.12))
            Text("Try saying").font(.subheadline.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
            Text("Siri may ask a follow-up for amount, milk type, side, or unit when a phrase leaves those details out.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            ForEach(Self.phrases, id: \.self) { phrase in
                Text("“\(phrase)”").font(.caption).foregroundStyle(YBABTheme.lavender)
            }
        }
        .liquidGlassCard()
        .onAppear(perform: hydrate)
        .onChange(of: store.unit) { _, _ in hydrate() }
    }

    private func hydrate() {
        milk = FeedPresetStore.defaultMilkKind()
        amounts = FeedPresetStore.displayPresets(unit: store.unit).map { value in
            store.unit == .oz ? String(format: "%g", value) : "\(Int(value.rounded()))"
        }
    }

    private func savePresets() {
        let parsed = amounts.compactMap { Double($0.replacingOccurrences(of: ",", with: ".")) }
        FeedPresetStore.saveDisplayAmounts(parsed, unit: store.unit)
        hydrate()
        Task { await store.refreshLiveActivity() }
    }

    static let phrases = [
        "Hey Siri, log 90 mL of breastmilk in Little Bean",
        "Hey Siri, start a right feed in Little Bean",
        "Hey Siri, start a feed on the right for 90 mL of breastmilk in Little Bean",
        "Hey Siri, log a feed in Little Bean",
        "Hey Siri, finish feed in Little Bean",
        "Hey Siri, log a wet diaper in Little Bean",
        "Hey Siri, log a diaper in Little Bean",
        "Hey Siri, log a pump session in Little Bean",
    ]
}
