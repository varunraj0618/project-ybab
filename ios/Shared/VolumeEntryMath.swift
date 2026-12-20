import Foundation

/// Snapping, conversion, and preset matching for in-app milk volume entry.
enum VolumeEntryMath {
    static let mlStep = 5.0
    static let ozStep = 0.5
    static let defaultMaxMl = 300.0
    static let defaultMaxOz = 10.0

    static func step(for unit: VolumeUnit) -> Double {
        unit == .oz ? ozStep : mlStep
    }

    static func defaultMax(for unit: VolumeUnit) -> Double {
        unit == .oz ? defaultMaxOz : defaultMaxMl
    }

    static func sliderMax(unit: VolumeUnit, presets: [Double] = [], current: Double? = nil) -> Double {
        let peak = presets.max() ?? 0
        let live = current.map { snap($0, unit: unit) } ?? 0
        let overflow = live > defaultMax(for: unit) ? live : 0
        return max(defaultMax(for: unit), snap(peak, unit: unit), overflow)
    }

    static func sliderRange(unit: VolumeUnit, presets: [Double] = [], current: Double? = nil) -> ClosedRange<Double> {
        0...sliderMax(unit: unit, presets: presets, current: current)
    }

    static func snap(_ amount: Double, unit: VolumeUnit) -> Double {
        let step = step(for: unit)
        guard step > 0 else { return amount }
        let snapped = (amount / step).rounded() * step
        if unit == .oz {
            return (snapped * 2).rounded() / 2
        }
        return snapped.rounded()
    }

    static func clamp(_ amount: Double, unit: VolumeUnit, presets: [Double] = [], current: Double? = nil) -> Double {
        let range = sliderRange(unit: unit, presets: presets, current: current)
        return min(max(amount, range.lowerBound), range.upperBound)
    }

    static func normalize(_ amount: Double, unit: VolumeUnit, presets: [Double] = [], current: Double? = nil) -> Double {
        clamp(snap(amount, unit: unit), unit: unit, presets: presets, current: current)
    }

    static func displayAmount(fromMl ml: Double, unit: VolumeUnit, presets: [Double] = []) -> Double {
        let raw = TrackerMath.displayAmount(fromMl: max(ml, 0), unit: unit)
        return normalize(raw, unit: unit, presets: presets, current: raw)
    }

    static func millilitres(fromDisplay amount: Double, unit: VolumeUnit, presets: [Double] = []) -> Double {
        TrackerMath.millilitres(from: normalize(amount, unit: unit, presets: presets, current: amount), unit: unit)
    }

    static func convertDisplay(_ amount: Double, from: VolumeUnit, to: VolumeUnit, presets: [Double] = []) -> Double {
        displayAmount(fromMl: TrackerMath.millilitres(from: amount, unit: from), unit: to, presets: presets)
    }

    static func nudge(_ amount: Double, steps: Int, unit: VolumeUnit, presets: [Double] = []) -> Double {
        normalize(amount + Double(steps) * step(for: unit), unit: unit, presets: presets, current: amount)
    }

    static func matchingPreset(amount: Double, presets: [Double], unit: VolumeUnit) -> Double? {
        let current = normalize(amount, unit: unit, presets: presets, current: amount)
        return presets.first { abs(normalize($0, unit: unit, presets: presets, current: $0) - current) < 0.001 }
    }

    static func isPresetActive(_ preset: Double, amount: Double, presets: [Double], unit: VolumeUnit) -> Bool {
        guard let match = matchingPreset(amount: amount, presets: presets, unit: unit) else { return false }
        return abs(normalize(match, unit: unit, presets: presets, current: match) - normalize(preset, unit: unit, presets: presets, current: preset)) < 0.001
    }

    static func primaryReadout(_ amount: Double, unit: VolumeUnit, presets: [Double] = []) -> String {
        let value = normalize(amount, unit: unit, presets: presets, current: amount)
        if unit == .oz {
            if abs(value - value.rounded()) < 0.001 { return "\(Int(value.rounded())) oz" }
            return String(format: "%.1f oz", value)
        }
        return "\(Int(value.rounded())) mL"
    }

    static func secondaryReadout(_ amount: Double, unit: VolumeUnit, presets: [Double] = []) -> String {
        let ml = millilitres(fromDisplay: amount, unit: unit, presets: presets)
        if unit == .oz {
            return "\(Int(ml.rounded())) mL"
        }
        return String(format: "%.1f oz", ml / TrackerMath.mlPerOz)
    }

    static func configuredPresets(unit: VolumeUnit, defaults: UserDefaults = .standard) -> [Double] {
        FeedPresetStore.displayPresets(unit: unit, defaults: defaults)
    }

    static func applyingPreset(_ preset: Double, unit: VolumeUnit, presets: [Double]) -> Double {
        normalize(preset, unit: unit, presets: presets, current: preset)
    }
}
