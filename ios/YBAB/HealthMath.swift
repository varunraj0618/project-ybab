import Foundation

enum HealthEntryType: String, Codable, CaseIterable, Identifiable {
    case medication, vitamin, temperature, vaccine, symptom, teething
    var id: String { rawValue }
    var label: String {
        switch self {
        case .medication: return "Medicine"
        case .vitamin: return "Vitamin"
        case .temperature: return "Temperature"
        case .vaccine: return "Vaccine"
        case .symptom: return "Symptom"
        case .teething: return "Teething"
        }
    }
}

struct CDCVaccineDose: Identifiable, Hashable {
    var id: String
    var milestone: String
    var name: String
    var ageMonths: Int
}

struct PrimaryTooth: Identifiable, Hashable {
    var code: String
    var name: String
    var jaw: ToothJaw
    var id: String { code }
}

enum ToothJaw: String, Codable {
    case upper, lower
}

enum HealthMath {
    static let vitaminDName = "Vitamin D Drop"
    static let vitaminDDosage = "400 IU"

    /// CDC infant immunization milestones. Educational reference only — not medical advice.
    static let cdcSchedule: [CDCVaccineDose] = [
        CDCVaccineDose(id: "hepb-birth", milestone: "Birth", name: "HepB (Birth)", ageMonths: 0),
        CDCVaccineDose(id: "hepb-2m", milestone: "2 months", name: "HepB (1–2 months)", ageMonths: 2),
        CDCVaccineDose(id: "rv-2m", milestone: "2 months", name: "RV (2-Month)", ageMonths: 2),
        CDCVaccineDose(id: "dtap-2m", milestone: "2 months", name: "DTaP (2-Month)", ageMonths: 2),
        CDCVaccineDose(id: "hib-2m", milestone: "2 months", name: "Hib (2-Month)", ageMonths: 2),
        CDCVaccineDose(id: "pcv-2m", milestone: "2 months", name: "PCV (2-Month)", ageMonths: 2),
        CDCVaccineDose(id: "ipv-2m", milestone: "2 months", name: "IPV (2-Month)", ageMonths: 2),
        CDCVaccineDose(id: "rv-4m", milestone: "4 months", name: "RV (4-Month)", ageMonths: 4),
        CDCVaccineDose(id: "dtap-4m", milestone: "4 months", name: "DTaP (4-Month)", ageMonths: 4),
        CDCVaccineDose(id: "hib-4m", milestone: "4 months", name: "Hib (4-Month)", ageMonths: 4),
        CDCVaccineDose(id: "pcv-4m", milestone: "4 months", name: "PCV (4-Month)", ageMonths: 4),
        CDCVaccineDose(id: "ipv-4m", milestone: "4 months", name: "IPV (4-Month)", ageMonths: 4),
        CDCVaccineDose(id: "hepb-6m", milestone: "6 months", name: "HepB (6–18 months)", ageMonths: 6),
        CDCVaccineDose(id: "rv-6m", milestone: "6 months", name: "RV (6-Month)", ageMonths: 6),
        CDCVaccineDose(id: "dtap-6m", milestone: "6 months", name: "DTaP (6-Month)", ageMonths: 6),
        CDCVaccineDose(id: "hib-6m", milestone: "6 months", name: "Hib (6-Month)", ageMonths: 6),
        CDCVaccineDose(id: "pcv-6m", milestone: "6 months", name: "PCV (6-Month)", ageMonths: 6),
        CDCVaccineDose(id: "ipv-6m", milestone: "6 months", name: "IPV (6–18 months)", ageMonths: 6),
        CDCVaccineDose(id: "flu-6m", milestone: "6 months", name: "Influenza (yearly from 6 months)", ageMonths: 6),
        CDCVaccineDose(id: "hib-12m", milestone: "12 months", name: "Hib (12–15 months)", ageMonths: 12),
        CDCVaccineDose(id: "pcv-12m", milestone: "12 months", name: "PCV (12–15 months)", ageMonths: 12),
        CDCVaccineDose(id: "mmr-12m", milestone: "12 months", name: "MMR (12–15 months)", ageMonths: 12),
        CDCVaccineDose(id: "var-12m", milestone: "12 months", name: "Varicella (12–15 months)", ageMonths: 12),
        CDCVaccineDose(id: "hepa-12m", milestone: "12 months", name: "HepA (12–23 months)", ageMonths: 12),
        CDCVaccineDose(id: "dtap-15m", milestone: "15 months", name: "DTaP (15–18 months)", ageMonths: 15),
        CDCVaccineDose(id: "hepa-18m", milestone: "18 months", name: "HepA (2nd dose, 6 months after 1st)", ageMonths: 18),
    ]

    static let primaryTeeth: [PrimaryTooth] = [
        PrimaryTooth(code: "UR-2M", name: "Upper right 2nd molar", jaw: .upper),
        PrimaryTooth(code: "UR-1M", name: "Upper right 1st molar", jaw: .upper),
        PrimaryTooth(code: "UR-C", name: "Upper right canine", jaw: .upper),
        PrimaryTooth(code: "UR-LI", name: "Upper right lateral incisor", jaw: .upper),
        PrimaryTooth(code: "UR-CI", name: "Upper right central incisor", jaw: .upper),
        PrimaryTooth(code: "UL-CI", name: "Upper left central incisor", jaw: .upper),
        PrimaryTooth(code: "UL-LI", name: "Upper left lateral incisor", jaw: .upper),
        PrimaryTooth(code: "UL-C", name: "Upper left canine", jaw: .upper),
        PrimaryTooth(code: "UL-1M", name: "Upper left 1st molar", jaw: .upper),
        PrimaryTooth(code: "UL-2M", name: "Upper left 2nd molar", jaw: .upper),
        PrimaryTooth(code: "LR-2M", name: "Lower right 2nd molar", jaw: .lower),
        PrimaryTooth(code: "LR-1M", name: "Lower right 1st molar", jaw: .lower),
        PrimaryTooth(code: "LR-C", name: "Lower right canine", jaw: .lower),
        PrimaryTooth(code: "LR-LI", name: "Lower right lateral incisor", jaw: .lower),
        PrimaryTooth(code: "LR-CI", name: "Lower right central incisor", jaw: .lower),
        PrimaryTooth(code: "LL-CI", name: "Lower left central incisor", jaw: .lower),
        PrimaryTooth(code: "LL-LI", name: "Lower left lateral incisor", jaw: .lower),
        PrimaryTooth(code: "LL-C", name: "Lower left canine", jaw: .lower),
        PrimaryTooth(code: "LL-1M", name: "Lower left 1st molar", jaw: .lower),
        PrimaryTooth(code: "LL-2M", name: "Lower left 2nd molar", jaw: .lower),
    ]

    static func tooth(code: String) -> PrimaryTooth? {
        primaryTeeth.first { $0.code == code }
    }

    static func eruptedTeeth(from logs: [HealthLog]) -> [String: Date] {
        var map: [String: Date] = [:]
        for log in logs where log.entryType == .teething {
            guard let code = log.toothCode, !code.isEmpty else { continue }
            if let existing = map[code] {
                map[code] = min(existing, log.loggedAt)
            } else {
                map[code] = log.loggedAt
            }
        }
        return map
    }

    static func completedVaccines(from logs: [HealthLog]) -> [String: Date] {
        var map: [String: Date] = [:]
        for log in logs where log.entryType == .vaccine {
            if let existing = map[log.name] {
                map[log.name] = min(existing, log.loggedAt)
            } else {
                map[log.name] = log.loggedAt
            }
        }
        return map
    }

    static func lastVitaminD(from logs: [HealthLog]) -> HealthLog? {
        logs.filter { $0.entryType == .vitamin && $0.name.localizedCaseInsensitiveContains("vitamin d") }
            .sorted { $0.loggedAt > $1.loggedAt }
            .first
    }

    static func lastTemperature(from logs: [HealthLog]) -> HealthLog? {
        logs.filter { $0.entryType == .temperature }
            .sorted { $0.loggedAt > $1.loggedAt }
            .first
    }

    static func detail(for log: HealthLog, unit: TemperatureUnit) -> String {
        var bits = [log.entryType.label, log.name]
        if let dosage = log.dosage, !dosage.isEmpty { bits.append(dosage) }
        if let temp = log.temperatureC {
            bits.append(GrowthMath.displayTemperature(temp, unit: unit))
            if GrowthMath.isFever(temp) { bits.append("Fever") }
        }
        if let code = log.toothCode, let tooth = tooth(code: code) {
            bits.append(tooth.name)
        }
        return bits.joined(separator: " · ")
    }
}
