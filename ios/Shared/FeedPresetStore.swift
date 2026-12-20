import Foundation

enum BottleMilkKind: String, Codable, CaseIterable, Identifiable {
    case breastMilk = "breast_milk_bottle"
    case formula = "formula_bottle"

    var id: String { rawValue }

    var feedType: FeedType {
        self == .formula ? .formulaBottle : .breastMilkBottle
    }

    var shortLabel: String { self == .formula ? "Formula" : "BM" }

    var spokenLabel: String { self == .formula ? "formula" : "breast milk" }

    mutating func toggle() {
        self = self == .formula ? .breastMilk : .formula
    }
}

struct FeedPreset: Codable, Hashable, Identifiable {
    var id: UUID
    var amountMl: Double

    init(id: UUID = UUID(), amountMl: Double) {
        self.id = id
        self.amountMl = amountMl
    }
}

enum FeedPresetStore {
    static let presetsMlKey = "ybab.feedPresets.ml"
    static let presetsOzKey = "ybab.feedPresets.oz"
    static let milkKindKey = "ybab.defaultBottleMilk"
    static let unitKey = "ybab.volumeUnit"
    static let maxPresets = 4
    static let minPresets = 3

    static let defaultMlAmounts: [Double] = [60, 90, 120]
    static let defaultOzAmounts: [Double] = [2, 3, 4]

    static func savedUnit(defaults: UserDefaults = .standard) -> VolumeUnit {
        defaults.string(forKey: unitKey) == VolumeUnit.oz.rawValue ? .oz : .ml
    }

    static func defaultMilkKind(defaults: UserDefaults = .standard) -> BottleMilkKind {
        BottleMilkKind(rawValue: defaults.string(forKey: milkKindKey) ?? "") ?? .breastMilk
    }

    static func setDefaultMilkKind(_ kind: BottleMilkKind, defaults: UserDefaults = .standard) {
        defaults.set(kind.rawValue, forKey: milkKindKey)
    }

    static func defaultAmounts(for unit: VolumeUnit) -> [Double] {
        unit == .oz ? defaultOzAmounts : defaultMlAmounts
    }

    static func defaultPresetsMl(for unit: VolumeUnit) -> [Double] {
        defaultAmounts(for: unit).map { TrackerMath.millilitres(from: $0, unit: unit) }
    }

    static func presetsMl(unit: VolumeUnit? = nil, defaults: UserDefaults = .standard) -> [Double] {
        let resolved = unit ?? savedUnit(defaults: defaults)
        let key = resolved == .oz ? presetsOzKey : presetsMlKey
        if let stored = defaults.array(forKey: key) as? [Double], stored.count >= minPresets {
            return Array(stored.prefix(maxPresets)).map { max($0, 1) }
        }
        if let stored = defaults.array(forKey: key) as? [NSNumber], stored.count >= minPresets {
            return Array(stored.prefix(maxPresets)).map { max($0.doubleValue, 1) }
        }
        return defaultPresetsMl(for: resolved)
    }

    static func displayPresets(unit: VolumeUnit? = nil, defaults: UserDefaults = .standard) -> [Double] {
        let resolved = unit ?? savedUnit(defaults: defaults)
        return presetsMl(unit: resolved, defaults: defaults).map { TrackerMath.displayAmount(fromMl: $0, unit: resolved) }
    }

    static func pillLabels(unit: VolumeUnit? = nil, defaults: UserDefaults = .standard) -> [String] {
        let resolved = unit ?? savedUnit(defaults: defaults)
        return presetsMl(unit: resolved, defaults: defaults).map { "+\(TrackerMath.compactQuantity($0, unit: resolved))" }
    }

    static func saveDisplayAmounts(_ amounts: [Double], unit: VolumeUnit, defaults: UserDefaults = .standard) {
        let cleaned = sanitize(amounts, unit: unit)
        let ml = cleaned.map { TrackerMath.millilitres(from: $0, unit: unit) }
        defaults.set(ml, forKey: unit == .oz ? presetsOzKey : presetsMlKey)
    }

    static func sanitize(_ amounts: [Double], unit: VolumeUnit) -> [Double] {
        var next = amounts.map { max($0, unit == .oz ? 0.5 : 5) }
        if next.count < minPresets {
            next.append(contentsOf: defaultAmounts(for: unit).dropFirst(next.count))
        }
        if next.count > maxPresets { next = Array(next.prefix(maxPresets)) }
        return next
    }

    static func reset(unit: VolumeUnit, defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: unit == .oz ? presetsOzKey : presetsMlKey)
    }
}
