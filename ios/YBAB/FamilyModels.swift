import Foundation

enum ObservationStatus: String, Codable, CaseIterable, Identifiable {
    case observed, notYet = "not_yet", unsure
    var id: String { rawValue }
    var label: String {
        switch self {
        case .observed: return "Observed"
        case .notYet: return "Not yet"
        case .unsure: return "Unsure"
        }
    }
}

enum JournalCategory: String, Codable, CaseIterable, Identifiable {
    case firstSmile = "first-smile"
    case firstCoo = "first-coo"
    case firstHeadLift = "first-head-lift"
    case firstEyeContact = "first-eye-contact"
    case bonding, observation, custom
    var id: String { rawValue }
    var label: String {
        switch self {
        case .firstSmile: return "First smile"
        case .firstCoo: return "First coo"
        case .firstHeadLift: return "First head lift"
        case .firstEyeContact: return "First eye contact"
        case .bonding: return "Bonding"
        case .observation: return "Observation"
        case .custom: return "Custom"
        }
    }
}

struct ParentProfile: Codable, Hashable {
    var id: UUID
    var displayName: String
    var role: String
}

struct FamilyRecord: Codable, Hashable {
    var id: UUID
    var name: String
}

struct FamilyMember: Codable, Identifiable, Hashable {
    var userId: UUID
    var familyId: UUID
    var displayName: String
    var role: String
    var memberRole: String
    var joinedAt: Date
    var id: UUID { userId }
}

struct Observation: Codable, Identifiable, Hashable {
    var id: UUID
    var babyId: UUID
    var skillId: String
    var status: ObservationStatus
    var observedOn: String?
    var notes: String
    var recordedBy: UUID?
    var recordedByName: String
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case babyId = "baby_id"
        case skillId = "skill_slug"
        case status
        case observedOn = "observed_on"
        case notes
        case recordedBy = "recorded_by"
        case recordedByName
        case updatedAt = "updated_at"
    }

    init(id: UUID, babyId: UUID, skillId: String, status: ObservationStatus, observedOn: String?, notes: String, recordedBy: UUID?, recordedByName: String, updatedAt: Date?) {
        self.id = id
        self.babyId = babyId
        self.skillId = skillId
        self.status = status
        self.observedOn = observedOn
        self.notes = notes
        self.recordedBy = recordedBy
        self.recordedByName = recordedByName
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        babyId = try c.decode(UUID.self, forKey: .babyId)
        skillId = try c.decode(String.self, forKey: .skillId)
        status = try c.decode(ObservationStatus.self, forKey: .status)
        observedOn = try c.decodeIfPresent(String.self, forKey: .observedOn)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        recordedBy = try c.decodeIfPresent(UUID.self, forKey: .recordedBy)
        recordedByName = try c.decodeIfPresent(String.self, forKey: .recordedByName) ?? "A parent"
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt)
    }
}

struct ActivityCompletion: Codable, Identifiable, Hashable {
    var id: UUID
    var babyId: UUID
    var activityId: String
    var completedOn: String
    var feedback: String
    var completedBy: UUID?
    var completedByName: String

    enum CodingKeys: String, CodingKey {
        case id
        case babyId = "baby_id"
        case activityId = "activity_slug"
        case completedOn = "completed_on"
        case feedback
        case completedBy = "completed_by"
        case completedByName
    }

    init(id: UUID, babyId: UUID, activityId: String, completedOn: String, feedback: String, completedBy: UUID?, completedByName: String) {
        self.id = id
        self.babyId = babyId
        self.activityId = activityId
        self.completedOn = completedOn
        self.feedback = feedback
        self.completedBy = completedBy
        self.completedByName = completedByName
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        babyId = try c.decode(UUID.self, forKey: .babyId)
        activityId = try c.decode(String.self, forKey: .activityId)
        completedOn = try c.decode(String.self, forKey: .completedOn)
        feedback = try c.decodeIfPresent(String.self, forKey: .feedback) ?? ""
        completedBy = try c.decodeIfPresent(UUID.self, forKey: .completedBy)
        completedByName = try c.decodeIfPresent(String.self, forKey: .completedByName) ?? "A parent"
    }
}

struct LessonCompletion: Codable, Identifiable, Hashable {
    var id: UUID
    var babyId: UUID
    var lessonId: String
    var completedBy: UUID?
    var completedByName: String
    var completedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case babyId = "baby_id"
        case lessonId = "lesson_slug"
        case completedBy = "completed_by"
        case completedByName
        case completedAt = "completed_at"
    }

    init(id: UUID, babyId: UUID, lessonId: String, completedBy: UUID?, completedByName: String, completedAt: Date?) {
        self.id = id
        self.babyId = babyId
        self.lessonId = lessonId
        self.completedBy = completedBy
        self.completedByName = completedByName
        self.completedAt = completedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        babyId = try c.decode(UUID.self, forKey: .babyId)
        lessonId = try c.decode(String.self, forKey: .lessonId)
        completedBy = try c.decodeIfPresent(UUID.self, forKey: .completedBy)
        completedByName = try c.decodeIfPresent(String.self, forKey: .completedByName) ?? "A parent"
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
    }
}

struct JournalEntry: Codable, Identifiable, Hashable {
    var id: UUID
    var babyId: UUID
    var category: JournalCategory
    var title: String
    var description: String
    var entryDate: String
    var babyAgeDays: Int
    var authorId: UUID?
    var authorName: String
    var photoPath: String?
    var createdAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case babyId = "baby_id"
        case category, title, description
        case entryDate = "entry_date"
        case babyAgeDays = "baby_age_days"
        case authorId = "author_id"
        case authorName
        case photoPath
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    init(id: UUID, babyId: UUID, category: JournalCategory, title: String, description: String, entryDate: String, babyAgeDays: Int, authorId: UUID?, authorName: String, photoPath: String?, createdAt: Date?, updatedAt: Date?) {
        self.id = id
        self.babyId = babyId
        self.category = category
        self.title = title
        self.description = description
        self.entryDate = entryDate
        self.babyAgeDays = babyAgeDays
        self.authorId = authorId
        self.authorName = authorName
        self.photoPath = photoPath
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        babyId = try c.decode(UUID.self, forKey: .babyId)
        category = try c.decode(JournalCategory.self, forKey: .category)
        title = try c.decode(String.self, forKey: .title)
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        entryDate = try c.decode(String.self, forKey: .entryDate)
        babyAgeDays = try c.decodeIfPresent(Int.self, forKey: .babyAgeDays) ?? 0
        authorId = try c.decodeIfPresent(UUID.self, forKey: .authorId)
        authorName = try c.decodeIfPresent(String.self, forKey: .authorName) ?? "A parent"
        photoPath = try c.decodeIfPresent(String.self, forKey: .photoPath)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt)
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt)
    }
}

struct FamilyEvent: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var actorId: UUID?
    var actorName: String
    var kind: String
    var summary: String
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case actorId = "actor_id"
        case actorName
        case kind, summary
        case createdAt = "created_at"
    }

    init(id: UUID, familyId: UUID, actorId: UUID?, actorName: String, kind: String, summary: String, createdAt: Date) {
        self.id = id
        self.familyId = familyId
        self.actorId = actorId
        self.actorName = actorName
        self.kind = kind
        self.summary = summary
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        familyId = try c.decode(UUID.self, forKey: .familyId)
        actorId = try c.decodeIfPresent(UUID.self, forKey: .actorId)
        actorName = try c.decodeIfPresent(String.self, forKey: .actorName) ?? "A parent"
        kind = try c.decode(String.self, forKey: .kind)
        summary = try c.decode(String.self, forKey: .summary)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }
}

struct FamilyInvitation: Codable, Identifiable, Hashable {
    var id: UUID
    var familyId: UUID
    var email: String?
    var expiresAt: Date
    var acceptedAt: Date?
    var revokedAt: Date?
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case familyId = "family_id"
        case email
        case expiresAt = "expires_at"
        case acceptedAt = "accepted_at"
        case revokedAt = "revoked_at"
        case createdAt = "created_at"
    }
}

struct FamilySnapshot: Codable {
    var profile: ParentProfile
    var family: FamilyRecord
    var members: [FamilyMember]
    var baby: BabyProfile
    var observations: [Observation]
    var activityCompletions: [ActivityCompletion]
    var lessonCompletions: [LessonCompletion]
    var journal: [JournalEntry]
    var feeds: [FeedLog]
    var diapers: [DiaperLog]
    var pumps: [PumpLog]
    var solids: [SolidLog]
    var sleeps: [SleepLog]
    var growth: [GrowthLog]
    var activities: [ActivityLog]
    var health: [HealthLog]
    var events: [FamilyEvent]
    var invitations: [FamilyInvitation]

    enum CodingKeys: String, CodingKey {
        case profile, family, members, baby, observations, activityCompletions, lessonCompletions
        case journal, feeds, diapers, pumps, solids, sleeps, growth, activities, health, events, invitations
    }

    init(
        profile: ParentProfile,
        family: FamilyRecord,
        members: [FamilyMember],
        baby: BabyProfile,
        observations: [Observation],
        activityCompletions: [ActivityCompletion],
        lessonCompletions: [LessonCompletion],
        journal: [JournalEntry],
        feeds: [FeedLog],
        diapers: [DiaperLog],
        pumps: [PumpLog],
        solids: [SolidLog] = [],
        sleeps: [SleepLog] = [],
        growth: [GrowthLog] = [],
        activities: [ActivityLog] = [],
        health: [HealthLog] = [],
        events: [FamilyEvent],
        invitations: [FamilyInvitation]
    ) {
        self.profile = profile
        self.family = family
        self.members = members
        self.baby = baby
        self.observations = observations
        self.activityCompletions = activityCompletions
        self.lessonCompletions = lessonCompletions
        self.journal = journal
        self.feeds = feeds
        self.diapers = diapers
        self.pumps = pumps
        self.solids = solids
        self.sleeps = sleeps
        self.growth = growth
        self.activities = activities
        self.health = health
        self.events = events
        self.invitations = invitations
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        profile = try c.decode(ParentProfile.self, forKey: .profile)
        family = try c.decode(FamilyRecord.self, forKey: .family)
        members = try c.decode([FamilyMember].self, forKey: .members)
        baby = try c.decode(BabyProfile.self, forKey: .baby)
        observations = try c.decode([Observation].self, forKey: .observations)
        activityCompletions = try c.decode([ActivityCompletion].self, forKey: .activityCompletions)
        lessonCompletions = try c.decode([LessonCompletion].self, forKey: .lessonCompletions)
        journal = try c.decode([JournalEntry].self, forKey: .journal)
        feeds = try c.decode([FeedLog].self, forKey: .feeds)
        diapers = try c.decode([DiaperLog].self, forKey: .diapers)
        pumps = try c.decode([PumpLog].self, forKey: .pumps)
        solids = try c.decodeIfPresent([SolidLog].self, forKey: .solids) ?? []
        sleeps = try c.decodeIfPresent([SleepLog].self, forKey: .sleeps) ?? []
        growth = try c.decodeIfPresent([GrowthLog].self, forKey: .growth) ?? []
        activities = try c.decodeIfPresent([ActivityLog].self, forKey: .activities) ?? []
        health = try c.decodeIfPresent([HealthLog].self, forKey: .health) ?? []
        events = try c.decode([FamilyEvent].self, forKey: .events)
        invitations = try c.decode([FamilyInvitation].self, forKey: .invitations)
    }
}
