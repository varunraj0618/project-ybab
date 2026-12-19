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

struct FeedLog: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var babyId: UUID
    var createdBy: UUID?
    var startedAt: Date
    var endedAt: Date?
    var durationSeconds: Int?
    var feedType: FeedType
    var quantityMl: Double?
    var notes: String
    var createdAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case babyId = "baby_id"
        case createdBy = "created_by"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case durationSeconds = "duration_seconds"
        case feedType = "feed_type"
        case quantityMl = "quantity_ml"
        case notes
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct PumpLog: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var babyId: UUID
    var createdBy: UUID?
    var startedAt: Date
    var endedAt: Date?
    var durationSeconds: Int?
    var leftMl: Double?
    var rightMl: Double?
    var totalMl: Double?
    var notes: String

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case babyId = "baby_id"
        case createdBy = "created_by"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case durationSeconds = "duration_seconds"
        case leftMl = "left_ml"
        case rightMl = "right_ml"
        case totalMl = "total_ml"
        case notes
    }

    var resolvedTotalMl: Double {
        if let totalMl { return totalMl }
        return (leftMl ?? 0) + (rightMl ?? 0)
    }
}

struct DiaperLog: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var babyId: UUID
    var createdBy: UUID?
    var changedAt: Date
    var diaperType: DiaperType
    var notes: String

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case babyId = "baby_id"
        case createdBy = "created_by"
        case changedAt = "changed_at"
        case diaperType = "diaper_type"
        case notes
    }
}

struct FamilyMembership: Codable {
    var familyId: UUID
    enum CodingKeys: String, CodingKey { case familyId = "family_id" }
}

struct BabyProfile: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var nickname: String
    var dateOfBirth: String
    var dueDate: String?
    var useCorrectedAge: Bool
    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case nickname
        case dateOfBirth = "date_of_birth"
        case dueDate = "due_date"
        case useCorrectedAge = "use_corrected_age"
    }

    init(id: UUID, familyId: UUID, nickname: String, dateOfBirth: String, dueDate: String? = nil, useCorrectedAge: Bool = false) {
        self.id = id
        self.familyId = familyId
        self.nickname = nickname
        self.dateOfBirth = dateOfBirth
        self.dueDate = dueDate
        self.useCorrectedAge = useCorrectedAge
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        familyId = try c.decode(UUID.self, forKey: .familyId)
        nickname = try c.decode(String.self, forKey: .nickname)
        dateOfBirth = try c.decode(String.self, forKey: .dateOfBirth)
        dueDate = try c.decodeIfPresent(String.self, forKey: .dueDate)
        useCorrectedAge = try c.decodeIfPresent(Bool.self, forKey: .useCorrectedAge) ?? false
    }
}

struct AuthSession: Codable {
    var accessToken: String
    var refreshToken: String
    var userId: UUID
    var email: String?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case user
    }

    struct User: Codable {
        var id: UUID
        var email: String?
    }

    var user: User?

    init(accessToken: String, refreshToken: String, userId: UUID, email: String?) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.userId = userId
        self.email = email
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        accessToken = try c.decode(String.self, forKey: .accessToken)
        refreshToken = try c.decode(String.self, forKey: .refreshToken)
        let user = try c.decodeIfPresent(User.self, forKey: .user)
        self.user = user
        userId = user?.id ?? UUID()
        email = user?.email
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(accessToken, forKey: .accessToken)
        try c.encode(refreshToken, forKey: .refreshToken)
        try c.encode(User(id: userId, email: email), forKey: .user)
    }
}

enum VolumeUnit: String {
    case ml, oz
}

enum TrackerMath {
    static let mlPerOz = 29.5735295625

    static func displayQuantity(_ ml: Double?, unit: VolumeUnit) -> String {
        guard let ml else { return "" }
        if unit == .oz { return String(format: "%.1f oz", ml / mlPerOz) }
        return "\(Int(ml.rounded())) mL"
    }

    static func pumpDetail(for pump: PumpLog, unit: VolumeUnit) -> String {
        var bits = ["Pump"]
        let qty = displayQuantity(pump.resolvedTotalMl, unit: unit)
        if !qty.isEmpty { bits.append(qty) }
        if pump.leftMl != nil || pump.rightMl != nil {
            bits.append("L \(displayQuantity(pump.leftMl ?? 0, unit: unit)) · R \(displayQuantity(pump.rightMl ?? 0, unit: unit))")
        }
        if let seconds = pump.durationSeconds { bits.append(formatDuration(seconds)) }
        return bits.joined(separator: " · ")
    }

    static func detail(for feed: FeedLog, unit: VolumeUnit) -> String {
        var bits = [feed.feedType.label]
        let qty = displayQuantity(feed.quantityMl, unit: unit)
        if !qty.isEmpty { bits.append(qty) }
        if let seconds = feed.durationSeconds { bits.append(formatDuration(seconds)) }
        return bits.joined(separator: " · ")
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
