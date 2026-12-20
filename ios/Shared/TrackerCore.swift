import Foundation

enum FeedType: String, Codable, CaseIterable, Identifiable {
    case breastNursingLeft = "breast_nursing_left"
    case breastNursingRight = "breast_nursing_right"
    case breastNursingBoth = "breast_nursing_both"
    case breastMilkBottle = "breast_milk_bottle"
    case formulaBottle = "formula_bottle"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .breastNursingLeft: return "Nursing · left"
        case .breastNursingRight: return "Nursing · right"
        case .breastNursingBoth: return "Nursing · both"
        case .breastMilkBottle: return "Breast milk bottle"
        case .formulaBottle: return "Formula bottle"
        }
    }

    var shortLabel: String {
        switch self {
        case .breastNursingLeft: return "Nursing"
        case .breastNursingRight: return "Nursing"
        case .breastNursingBoth: return "Nursing"
        case .breastMilkBottle: return "Breast Milk"
        case .formulaBottle: return "Formula"
        }
    }

    var isBottle: Bool { self == .breastMilkBottle || self == .formulaBottle }
    var isNursing: Bool { rawValue.hasPrefix("breast_nursing_") }
}

enum DiaperType: String, Codable, CaseIterable, Identifiable {
    case wet, dirty, mixed, dry
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

enum VolumeUnit: String, Codable, CaseIterable {
    case ml, oz

    var shortLabel: String { self == .oz ? "oz" : "mL" }
}

enum TrackerMath {
    static let mlPerOz = 29.5735295625

    static func millilitres(from amount: Double, unit: VolumeUnit) -> Double {
        unit == .oz ? amount * mlPerOz : amount
    }

    static func displayAmount(fromMl ml: Double, unit: VolumeUnit) -> Double {
        unit == .oz ? ml / mlPerOz : ml
    }

    static func displayQuantity(_ ml: Double?, unit: VolumeUnit) -> String {
        guard let ml else { return "" }
        if unit == .oz { return String(format: "%.1f oz", ml / mlPerOz) }
        return "\(Int(ml.rounded())) mL"
    }

    static func compactQuantity(_ ml: Double, unit: VolumeUnit) -> String {
        if unit == .oz {
            let oz = ml / mlPerOz
            if abs(oz - oz.rounded()) < 0.05 { return "\(Int(oz.rounded())) oz" }
            return String(format: "%.1f oz", oz)
        }
        return "\(Int(ml.rounded())) mL"
    }

    static func formatDuration(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}

enum ISO8601 {
    static let fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    static let plain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func parse(_ raw: String) -> Date? {
        fractional.date(from: raw) ?? plain.date(from: raw)
    }

    static func string(_ date: Date) -> String {
        fractional.string(from: date)
    }
}

extension Notification.Name {
    static let ybabLogsDidChange = Notification.Name("ybab.logsDidChange")
}
