import SwiftUI

struct MilkVolumePicker: View {
    @Binding var amountMl: Double
    var unit: VolumeUnit
    var tint: Color = YBABTheme.bottle
    var presets: [Double]

    private var displayAmount: Double {
        VolumeEntryMath.displayAmount(fromMl: amountMl, unit: unit, presets: presets)
    }

    private var range: ClosedRange<Double> {
        VolumeEntryMath.sliderRange(unit: unit, presets: presets, current: displayAmount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            readout
            presetRow
            sliderRow
            fineTuneRow
        }
        .liquidGlassCard(tint: tint)
        .accessibilityElement(children: .contain)
    }

    private var readout: some View {
        VStack(spacing: 4) {
            Text(VolumeEntryMath.primaryReadout(displayAmount, unit: unit, presets: presets))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(YBABTheme.ivory)
                .monospacedDigit()
                .frame(maxWidth: .infinity)
            Text(VolumeEntryMath.secondaryReadout(displayAmount, unit: unit, presets: presets))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(YBABTheme.mist)
                .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Volume")
        .accessibilityValue("\(VolumeEntryMath.primaryReadout(displayAmount, unit: unit, presets: presets)), \(VolumeEntryMath.secondaryReadout(displayAmount, unit: unit, presets: presets))")
    }

    private var presetRow: some View {
        HStack(spacing: 8) {
            ForEach(Array(presets.enumerated()), id: \.offset) { _, preset in
                let active = VolumeEntryMath.isPresetActive(preset, amount: displayAmount, presets: presets, unit: unit)
                Button {
                    applyDisplay(VolumeEntryMath.applyingPreset(preset, unit: unit, presets: presets))
                } label: {
                    Text(presetLabel(preset))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .foregroundStyle(active ? YBABTheme.night : YBABTheme.ivory)
                        .background(active ? Color.white.opacity(0.92) : Color.clear)
                        .clipShape(Capsule())
                }
                .liquidGlassPill(tint: active ? tint : nil)
                .accessibilityLabel("Preset \(presetLabel(preset))")
                .accessibilityAddTraits(active ? AccessibilityTraits.isSelected : AccessibilityTraits())
            }
        }
    }

    private var sliderRow: some View {
        VStack(spacing: 6) {
            Slider(
                value: Binding(
                    get: { displayAmount },
                    set: { applyDisplay($0) }
                ),
                in: range,
                step: VolumeEntryMath.step(for: unit)
            )
            .tint(tint)
            .accessibilityLabel("Milk volume")
            HStack {
                Text(VolumeEntryMath.primaryReadout(range.lowerBound, unit: unit, presets: presets))
                Spacer()
                Text(VolumeEntryMath.primaryReadout(range.upperBound, unit: unit, presets: presets))
            }
            .font(.caption)
            .foregroundStyle(YBABTheme.mist)
        }
    }

    private var fineTuneRow: some View {
        HStack(spacing: 12) {
            Button {
                applyDisplay(VolumeEntryMath.nudge(displayAmount, steps: -1, unit: unit, presets: presets))
            } label: {
                Image(systemName: "minus")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .foregroundStyle(YBABTheme.ivory)
            }
            .liquidGlassPill()
            .disabled(displayAmount <= range.lowerBound)
            .accessibilityLabel("Decrease volume")

            Text("Fine-tune \(unit == .oz ? "0.5 oz" : "5 mL")")
                .font(.caption.weight(.semibold))
                .foregroundStyle(YBABTheme.mist)
                .frame(maxWidth: .infinity)

            Button {
                applyDisplay(VolumeEntryMath.nudge(displayAmount, steps: 1, unit: unit, presets: presets))
            } label: {
                Image(systemName: "plus")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .foregroundStyle(YBABTheme.ivory)
            }
            .liquidGlassPill()
            .disabled(displayAmount >= range.upperBound)
            .accessibilityLabel("Increase volume")
        }
    }

    private func applyDisplay(_ value: Double) {
        amountMl = VolumeEntryMath.millilitres(fromDisplay: value, unit: unit, presets: presets)
    }

    private func presetLabel(_ preset: Double) -> String {
        VolumeEntryMath.primaryReadout(preset, unit: unit, presets: presets)
    }
}
