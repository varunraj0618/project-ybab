import Foundation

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

struct SolidLog: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var babyId: UUID
    var loggedBy: UUID?
    var loggedAt: Date
    var foodName: String
    var foodCategory: FoodCategory
    var preparation: SolidPreparation
    var portion: SolidPortion
    var preference: SolidPreference
    var allergens: [TopAllergen]
    var reaction: SolidReaction
    var reactionNotes: String
    var notes: String
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case babyId = "baby_id"
        case loggedBy = "logged_by"
        case loggedAt = "logged_at"
        case foodName = "food_name"
        case foodCategory = "food_category"
        case preparation
        case portion
        case preference
        case allergens
        case reaction
        case reactionNotes = "reaction_notes"
        case notes
        case createdAt = "created_at"
    }

    init(
        id: UUID,
        familyId: UUID,
        babyId: UUID,
        loggedBy: UUID?,
        loggedAt: Date,
        foodName: String,
        foodCategory: FoodCategory,
        preparation: SolidPreparation,
        portion: SolidPortion,
        preference: SolidPreference,
        allergens: [TopAllergen],
        reaction: SolidReaction,
        reactionNotes: String,
        notes: String,
        createdAt: Date? = nil
    ) {
        self.id = id
        self.familyId = familyId
        self.babyId = babyId
        self.loggedBy = loggedBy
        self.loggedAt = loggedAt
        self.foodName = foodName
        self.foodCategory = foodCategory
        self.preparation = preparation
        self.portion = portion
        self.preference = preference
        self.allergens = allergens
        self.reaction = reaction
        self.reactionNotes = reactionNotes
        self.notes = notes
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        familyId = try c.decode(UUID.self, forKey: .familyId)
        babyId = try c.decode(UUID.self, forKey: .babyId)
        loggedBy = try c.decodeIfPresent(UUID.self, forKey: .loggedBy)
        loggedAt = try c.decode(Date.self, forKey: .loggedAt)
        foodName = try c.decode(String.self, forKey: .foodName)
        foodCategory = try c.decode(FoodCategory.self, forKey: .foodCategory)
        preparation = try c.decode(SolidPreparation.self, forKey: .preparation)
        portion = try c.decode(SolidPortion.self, forKey: .portion)
        preference = try c.decode(SolidPreference.self, forKey: .preference)
        let rawAllergens = try c.decodeIfPresent([String].self, forKey: .allergens) ?? []
        allergens = rawAllergens.compactMap(TopAllergen.init(rawValue:))
        reaction = try c.decodeIfPresent(SolidReaction.self, forKey: .reaction) ?? .none
        reactionNotes = try c.decodeIfPresent(String.self, forKey: .reactionNotes) ?? ""
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt)
    }
}

struct SleepLog: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var babyId: UUID
    var loggedBy: UUID?
    var startedAt: Date
    var endedAt: Date?
    var durationMinutes: Int?
    var sleepType: SleepType
    var location: SleepLocation?
    var quality: SleepQuality?
    var notes: String
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case babyId = "baby_id"
        case loggedBy = "logged_by"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case durationMinutes = "duration_minutes"
        case sleepType = "sleep_type"
        case location
        case quality
        case notes
        case createdAt = "created_at"
    }

    var isActive: Bool { endedAt == nil }

    var resolvedDurationMinutes: Int {
        SleepMath.durationMinutes(startedAt: startedAt, endedAt: endedAt, stored: durationMinutes)
    }
}

struct GrowthLog: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var babyId: UUID
    var loggedBy: UUID?
    var measuredAt: Date
    var weightKg: Double?
    var lengthCm: Double?
    var headCm: Double?
    var notes: String
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case babyId = "baby_id"
        case loggedBy = "logged_by"
        case measuredAt = "measured_at"
        case weightKg = "weight_kg"
        case lengthCm = "length_cm"
        case headCm = "head_cm"
        case notes
        case createdAt = "created_at"
    }
}

struct ActivityLog: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var babyId: UUID
    var loggedBy: UUID?
    var activityType: BabyActivityType
    var startedAt: Date
    var endedAt: Date?
    var durationMinutes: Int?
    var notes: String
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case babyId = "baby_id"
        case loggedBy = "logged_by"
        case activityType = "activity_type"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case durationMinutes = "duration_minutes"
        case notes
        case createdAt = "created_at"
    }

    var isActive: Bool { endedAt == nil }

    var resolvedDurationMinutes: Int {
        ActivityMath.durationMinutes(startedAt: startedAt, endedAt: endedAt, stored: durationMinutes)
    }
}

struct HealthLog: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var babyId: UUID
    var loggedBy: UUID?
    var loggedAt: Date
    var entryType: HealthEntryType
    var name: String
    var dosage: String?
    var temperatureC: Double?
    var toothCode: String?
    var notes: String
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case babyId = "baby_id"
        case loggedBy = "logged_by"
        case loggedAt = "logged_at"
        case entryType = "entry_type"
        case name
        case dosage
        case temperatureC = "temperature_c"
        case toothCode = "tooth_code"
        case notes
        case createdAt = "created_at"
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

extension TrackerMath {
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
}

