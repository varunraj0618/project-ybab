import Foundation

enum GrowthSex: String, Codable, CaseIterable, Identifiable {
    case boy, girl, neutral
    var id: String { rawValue }
    var label: String {
        switch self {
        case .boy: return "Boy"
        case .girl: return "Girl"
        case .neutral: return "Neutral"
        }
    }
}

enum GrowthMetric: String, Codable, CaseIterable, Identifiable {
    case weight, length, head
    var id: String { rawValue }
    var label: String {
        switch self {
        case .weight: return "Weight"
        case .length: return "Length"
        case .head: return "Head"
        }
    }
}

enum WeightUnit: String, Codable, CaseIterable, Identifiable {
    case kg
    case lbOz = "lb_oz"
    var id: String { rawValue }
    var label: String { self == .kg ? "kg" : "lb/oz" }
}

enum LengthUnit: String, Codable, CaseIterable, Identifiable {
    case cm, inches = "in"
    var id: String { rawValue }
    var label: String { self == .cm ? "cm" : "in" }
}

enum TemperatureUnit: String, Codable, CaseIterable, Identifiable {
    case celsius = "c"
    case fahrenheit = "f"
    var id: String { rawValue }
    var label: String { self == .celsius ? "°C" : "°F" }
}

struct GrowthPercentile: Equatable {
    var metric: GrowthMetric
    var valueCanonical: Double
    var percentile: Double
    var ageMonths: Double
    var sex: GrowthSex

    var bandLabel: String {
        if percentile < 3 { return "Below 3rd" }
        if percentile < 15 { return "3rd–15th" }
        if percentile < 50 { return "15th–50th" }
        if percentile < 85 { return "50th–85th" }
        if percentile < 97 { return "85th–97th" }
        return "Above 97th"
    }

    var displayPercentile: String {
        if percentile < 1 { return "<1st" }
        if percentile > 99 { return ">99th" }
        let rounded = Int(percentile.rounded())
        return "\(rounded)\(GrowthMath.ordinalSuffix(rounded))"
    }
}

struct WHOCurvePoint: Equatable, Identifiable {
    var month: Double
    var p3: Double
    var p15: Double
    var p50: Double
    var p85: Double
    var p97: Double
    var id: Double { month }
}

enum GrowthMath {
    static let kgPerLb = 0.45359237
    static let kgPerOz = 0.028349523125
    static let cmPerInch = 2.54
    static let daysPerMonth = 30.4375
    static let feverC = 38.0
    static let feverF = 100.4

    static func kilograms(lb: Int, oz: Double) -> Double {
        Double(lb) * kgPerLb + oz * kgPerOz
    }

    static func poundsOunces(fromKg kg: Double) -> (lb: Int, oz: Double) {
        let totalOz = kg / kgPerOz
        var lb = Int(totalOz / 16.0)
        var oz = totalOz - Double(lb) * 16.0
        if oz >= 15.95 {
            lb += 1
            oz = 0
        }
        return (max(0, lb), max(0, oz))
    }

    static func kg(from value: Double, unit: WeightUnit, ounces: Double = 0) -> Double {
        unit == .kg ? value : kilograms(lb: Int(value), oz: ounces)
    }

    static func displayWeight(_ kg: Double?, unit: WeightUnit) -> String {
        guard let kg else { return "—" }
        if unit == .kg { return String(format: "%.2f kg", kg) }
        let pair = poundsOunces(fromKg: kg)
        return String(format: "%d lb %.1f oz", pair.lb, pair.oz)
    }

    static func centimeters(fromInches inches: Double) -> Double { inches * cmPerInch }
    static func inches(fromCm cm: Double) -> Double { cm / cmPerInch }

    static func cm(from value: Double, unit: LengthUnit) -> Double {
        unit == .cm ? value : centimeters(fromInches: value)
    }

    static func displayLength(_ cm: Double?, unit: LengthUnit) -> String {
        guard let cm else { return "—" }
        if unit == .cm { return String(format: "%.1f cm", cm) }
        return String(format: "%.1f in", inches(fromCm: cm))
    }

    static func celsius(fromFahrenheit f: Double) -> Double { (f - 32.0) * 5.0 / 9.0 }
    static func fahrenheit(fromCelsius c: Double) -> Double { c * 9.0 / 5.0 + 32.0 }

    static func celsius(from value: Double, unit: TemperatureUnit) -> Double {
        unit == .celsius ? value : celsius(fromFahrenheit: value)
    }

    static func displayTemperature(_ c: Double?, unit: TemperatureUnit) -> String {
        guard let c else { return "—" }
        if unit == .celsius { return String(format: "%.1f °C", c) }
        return String(format: "%.1f °F", fahrenheit(fromCelsius: c))
    }

    static func isFever(_ celsius: Double) -> Bool {
        celsius + 0.0001 >= feverC
    }

    static func ageMonths(dateOfBirth: String, on date: Date, dueDate: String? = nil, useCorrected: Bool = false) -> Double {
        let age = AgeMath.calculateAge(dateOfBirth: dateOfBirth, today: date, dueDate: dueDate, useCorrected: useCorrected)
        let days = Double(age.correctedDays ?? age.days)
        return min(24, max(0, days / daysPerMonth))
    }

    static func interpolatedRow(metric: GrowthMetric, sex: GrowthSex, ageMonths: Double) -> [Double] {
        let clamped = min(24, max(0, ageMonths))
        let lower = Int(floor(clamped))
        let upper = min(24, lower + 1)
        let t = clamped - Double(lower)
        let a = WHOGrowthData.row(metric: metric, sex: sex, month: lower)
        let b = WHOGrowthData.row(metric: metric, sex: sex, month: upper)
        return zip(a, b).map { $0 + ($1 - $0) * t }
    }

    static func percentile(
        value: Double,
        metric: GrowthMetric,
        sex: GrowthSex,
        ageMonths: Double
    ) -> GrowthPercentile {
        let row = interpolatedRow(metric: metric, sex: sex, ageMonths: ageMonths)
        let ranks = WHOGrowthData.percentileRanks
        let estimated: Double
        if value <= row[0] {
            let span = max(0.0001, row[1] - row[0])
            estimated = ranks[0] + (value - row[0]) / span * (ranks[1] - ranks[0])
        } else if value >= row[4] {
            let span = max(0.0001, row[4] - row[3])
            estimated = ranks[4] + (value - row[4]) / span * (ranks[4] - ranks[3])
        } else {
            var found = ranks[2]
            for i in 0..<4 {
                if value >= row[i] && value <= row[i + 1] {
                    let span = max(0.0001, row[i + 1] - row[i])
                    let t = (value - row[i]) / span
                    found = ranks[i] + t * (ranks[i + 1] - ranks[i])
                    break
                }
            }
            estimated = found
        }
        return GrowthPercentile(
            metric: metric,
            valueCanonical: value,
            percentile: min(99.9, max(0.1, estimated)),
            ageMonths: ageMonths,
            sex: sex
        )
    }

    static func curve(metric: GrowthMetric, sex: GrowthSex) -> [WHOCurvePoint] {
        WHOGrowthData.months.map { month in
            let row = WHOGrowthData.row(metric: metric, sex: sex, month: month)
            return WHOCurvePoint(month: Double(month), p3: row[0], p15: row[1], p50: row[2], p85: row[3], p97: row[4])
        }
    }

    static func ordinalSuffix(_ n: Int) -> String {
        let tens = n % 100
        if tens >= 11 && tens <= 13 { return "th" }
        switch n % 10 {
        case 1: return "st"
        case 2: return "nd"
        case 3: return "rd"
        default: return "th"
        }
    }

    static func detail(for log: GrowthLog, weightUnit: WeightUnit, lengthUnit: LengthUnit) -> String {
        var bits: [String] = []
        if let kg = log.weightKg { bits.append(displayWeight(kg, unit: weightUnit)) }
        if let cm = log.lengthCm { bits.append(displayLength(cm, unit: lengthUnit)) }
        if let head = log.headCm { bits.append("Head \(displayLength(head, unit: lengthUnit))") }
        return bits.isEmpty ? "Growth" : bits.joined(separator: " · ")
    }
}
