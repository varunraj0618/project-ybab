import Foundation

enum DemoIDs {
    static let family = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    static let baby = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
    static let dad = UUID(uuidString: "33333333-3333-3333-3333-333333333333")!
    static let mom = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!
}

final class DemoStore {
    static let shared = DemoStore()
    private let key = "ybab.ios.demo.v3"
    private(set) var snapshot: FamilySnapshot

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder.ybab.decode(FamilySnapshot.self, from: data) {
            snapshot = saved
        } else {
            snapshot = Self.seed()
            persist()
        }
    }

    func reset() {
        snapshot = Self.seed()
        persist()
    }

    func apply(_ mutate: (inout FamilySnapshot) -> Void) {
        mutate(&snapshot)
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder.ybab.encode(snapshot) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func seed(today: Date = Date()) -> FamilySnapshot {
        let dob = AgeMath.isoDate(AgeMath.addDays(today, -24))
        func day(_ n: Int) -> String { AgeMath.isoDate(AgeMath.addDays(today, -n)) }
        func ts(_ daysAgo: Int, _ h: Int, _ m: Int) -> Date {
            var comps = Calendar.current.dateComponents([.year, .month, .day], from: AgeMath.addDays(today, -daysAgo))
            comps.hour = h
            comps.minute = m
            var date = Calendar.current.date(from: comps) ?? today
            if daysAgo == 0 && date > today { date = today.addingTimeInterval(-20 * 60) }
            return date
        }
        func feed(_ daysAgo: Int, _ h: Int, _ m: Int, _ type: FeedType, qty: Double? = nil, seconds: Int? = nil, who: UUID = DemoIDs.mom) -> FeedLog {
            let start = ts(daysAgo, h, m)
            return FeedLog(
                id: UUID(), familyId: DemoIDs.family, babyId: DemoIDs.baby, createdBy: who,
                startedAt: start, endedAt: seconds.map { start.addingTimeInterval(TimeInterval($0)) },
                durationSeconds: seconds, feedType: type, quantityMl: qty, notes: "", createdAt: start, updatedAt: start
            )
        }
        func diaper(_ daysAgo: Int, _ h: Int, _ m: Int, _ type: DiaperType, who: UUID = DemoIDs.dad) -> DiaperLog {
            DiaperLog(id: UUID(), familyId: DemoIDs.family, babyId: DemoIDs.baby, createdBy: who, changedAt: ts(daysAgo, h, m), diaperType: type, notes: "")
        }
        func pump(_ daysAgo: Int, _ h: Int, _ m: Int, left: Double, right: Double, mins: Int) -> PumpLog {
            let start = ts(daysAgo, h, m)
            return PumpLog(
                id: UUID(), familyId: DemoIDs.family, babyId: DemoIDs.baby, createdBy: DemoIDs.mom,
                startedAt: start, endedAt: start.addingTimeInterval(TimeInterval(mins * 60)),
                durationSeconds: mins * 60, leftMl: left, rightMl: right, totalMl: left + right, notes: ""
            )
        }
        func sleep(_ daysAgo: Int, _ h: Int, _ m: Int, mins: Int, type: SleepType, location: SleepLocation, quality: SleepQuality, who: UUID = DemoIDs.mom) -> SleepLog {
            let start = ts(daysAgo, h, m)
            return SleepLog(
                id: UUID(), familyId: DemoIDs.family, babyId: DemoIDs.baby, loggedBy: who,
                startedAt: start, endedAt: start.addingTimeInterval(TimeInterval(mins * 60)),
                durationMinutes: mins, sleepType: type, location: location, quality: quality, notes: "", createdAt: start
            )
        }
        func solid(
            _ daysAgo: Int, _ h: Int, _ m: Int, _ name: String, category: FoodCategory,
            prep: SolidPreparation, portion: SolidPortion, preference: SolidPreference,
            allergens: [TopAllergen] = [], reaction: SolidReaction = .none, who: UUID = DemoIDs.dad
        ) -> SolidLog {
            let at = ts(daysAgo, h, m)
            return SolidLog(
                id: UUID(), familyId: DemoIDs.family, babyId: DemoIDs.baby, loggedBy: who, loggedAt: at,
                foodName: name, foodCategory: category, preparation: prep, portion: portion, preference: preference,
                allergens: allergens, reaction: reaction, reactionNotes: "",             notes: "Demo sample", createdAt: at
            )
        }
        func growth(_ daysAgo: Int, _ h: Int, kg: Double, length: Double, head: Double) -> GrowthLog {
            let at = ts(daysAgo, h, 0)
            return GrowthLog(
                id: UUID(), familyId: DemoIDs.family, babyId: DemoIDs.baby, loggedBy: DemoIDs.mom,
                measuredAt: at, weightKg: kg, lengthCm: length, headCm: head, notes: "Demo checkup", createdAt: at
            )
        }
        func activity(_ daysAgo: Int, _ h: Int, _ m: Int, _ type: BabyActivityType, mins: Int, who: UUID = DemoIDs.dad) -> ActivityLog {
            let start = ts(daysAgo, h, m)
            return ActivityLog(
                id: UUID(), familyId: DemoIDs.family, babyId: DemoIDs.baby, loggedBy: who,
                activityType: type, startedAt: start, endedAt: start.addingTimeInterval(TimeInterval(mins * 60)),
                durationMinutes: mins, notes: "", createdAt: start
            )
        }
        func health(
            _ daysAgo: Int, _ h: Int, _ m: Int, type: HealthEntryType, name: String,
            dosage: String? = nil, temp: Double? = nil, tooth: String? = nil, who: UUID = DemoIDs.mom
        ) -> HealthLog {
            let at = ts(daysAgo, h, m)
            return HealthLog(
                id: UUID(), familyId: DemoIDs.family, babyId: DemoIDs.baby, loggedBy: who, loggedAt: at,
                entryType: type, name: name, dosage: dosage, temperatureC: temp, toothCode: tooth,
                notes: "Demo sample", createdAt: at
            )
        }

        return FamilySnapshot(
            profile: ParentProfile(id: DemoIDs.dad, displayName: "Alex", role: "Dad"),
            family: FamilyRecord(id: DemoIDs.family, name: "The Bean Team"),
            members: [
                FamilyMember(userId: DemoIDs.dad, familyId: DemoIDs.family, displayName: "Alex", role: "Dad", memberRole: "owner", joinedAt: ts(20, 9, 0)),
                FamilyMember(userId: DemoIDs.mom, familyId: DemoIDs.family, displayName: "Sam", role: "Mom", memberRole: "parent", joinedAt: ts(19, 9, 0)),
            ],
            baby: BabyProfile(id: DemoIDs.baby, familyId: DemoIDs.family, nickname: "Bean", dateOfBirth: dob),
            observations: [
                Observation(id: UUID(), babyId: DemoIDs.baby, skillId: "active-limb-movement", status: .observed, observedOn: day(18), notes: "Big kicks during diaper changes!", recordedBy: DemoIDs.mom, recordedByName: "Sam", updatedAt: ts(18, 9, 0)),
                Observation(id: UUID(), babyId: DemoIDs.baby, skillId: "emotional-connection", status: .observed, observedOn: day(12), notes: "Settles fastest on Dad’s chest.", recordedBy: DemoIDs.dad, recordedByName: "Alex", updatedAt: ts(12, 9, 0)),
                Observation(id: UUID(), babyId: DemoIDs.baby, skillId: "visual-engagement", status: .observed, observedOn: day(2), notes: "Long stare during the morning feed.", recordedBy: DemoIDs.mom, recordedByName: "Sam", updatedAt: ts(2, 8, 0)),
                Observation(id: UUID(), babyId: DemoIDs.baby, skillId: "early-head-control", status: .unsure, observedOn: nil, notes: "", recordedBy: DemoIDs.dad, recordedByName: "Alex", updatedAt: ts(1, 9, 0)),
            ],
            activityCompletions: [
                ActivityCompletion(id: UUID(), babyId: DemoIDs.baby, activityId: "chest-tummy-time", completedOn: day(0), feedback: "Lifted head twice!", completedBy: DemoIDs.dad, completedByName: "Alex"),
                ActivityCompletion(id: UUID(), babyId: DemoIDs.baby, activityId: "face-time", completedOn: day(1), feedback: "", completedBy: DemoIDs.mom, completedByName: "Sam"),
            ],
            lessonCompletions: [
                LessonCompletion(id: UUID(), babyId: DemoIDs.baby, lessonId: "safe-newborn-sleep", completedBy: DemoIDs.mom, completedByName: "Sam", completedAt: ts(15, 9, 0)),
                LessonCompletion(id: UUID(), babyId: DemoIDs.baby, lessonId: "gas-grunting-digestion", completedBy: DemoIDs.dad, completedByName: "Alex", completedAt: ts(1, 21, 0)),
            ],
            journal: [
                JournalEntry(id: UUID(), babyId: DemoIDs.baby, category: .firstEyeContact, title: "First long look", description: "Bean held eye contact for what felt like forever during the 6am feed.", entryDate: day(2), babyAgeDays: 22, authorId: DemoIDs.mom, authorName: "Sam", photoPath: nil, createdAt: ts(2, 7, 0), updatedAt: ts(2, 7, 0)),
                JournalEntry(id: UUID(), babyId: DemoIDs.baby, category: .bonding, title: "First walk in the park", description: "Ten minutes of fresh air. Bean slept the whole way and we felt human again.", entryDate: day(9), babyAgeDays: 15, authorId: DemoIDs.dad, authorName: "Alex", photoPath: nil, createdAt: ts(9, 14, 0), updatedAt: ts(9, 14, 0)),
                JournalEntry(id: UUID(), babyId: DemoIDs.baby, category: .custom, title: "Welcome home, Bean", description: "The first night at home. Nobody slept, everybody smiled.", entryDate: day(22), babyAgeDays: 2, authorId: DemoIDs.dad, authorName: "Alex", photoPath: nil, createdAt: ts(22, 20, 0), updatedAt: ts(22, 20, 0)),
            ],
            feeds: [
                feed(0, 6, 10, .breastNursingLeft, seconds: 14 * 60),
                feed(0, 9, 5, .formulaBottle, qty: 90, who: DemoIDs.dad),
                feed(0, 12, 20, .breastMilkBottle, qty: 80),
                feed(1, 7, 0, .breastNursingBoth, seconds: 18 * 60),
                feed(1, 10, 30, .formulaBottle, qty: 100, who: DemoIDs.dad),
                feed(1, 14, 0, .breastMilkBottle, qty: 85),
                feed(1, 18, 15, .breastNursingRight, seconds: 12 * 60),
                feed(1, 22, 0, .formulaBottle, qty: 90, who: DemoIDs.dad),
                feed(2, 8, 0, .breastMilkBottle, qty: 75),
                feed(2, 12, 10, .formulaBottle, qty: 95, who: DemoIDs.dad),
                feed(2, 16, 40, .breastNursingLeft, seconds: 16 * 60),
                feed(2, 21, 5, .formulaBottle, qty: 90),
            ],
            diapers: [
                diaper(0, 6, 30, .wet, who: DemoIDs.mom), diaper(0, 9, 20, .mixed), diaper(0, 12, 40, .wet, who: DemoIDs.mom),
                diaper(1, 7, 25, .dirty, who: DemoIDs.mom), diaper(1, 11, 0, .wet), diaper(1, 15, 10, .wet, who: DemoIDs.mom),
                diaper(1, 19, 0, .mixed), diaper(1, 22, 20, .dry),
                diaper(2, 8, 20, .wet, who: DemoIDs.mom), diaper(2, 13, 0, .dirty), diaper(2, 17, 30, .wet, who: DemoIDs.mom), diaper(2, 21, 40, .mixed),
            ],
            pumps: [
                pump(0, 1, 10, left: 40, right: 35, mins: 18), pump(0, 4, 20, left: 45, right: 40, mins: 20),
                pump(0, 7, 5, left: 38, right: 42, mins: 16), pump(0, 10, 0, left: 50, right: 45, mins: 22),
                pump(0, 13, 15, left: 35, right: 30, mins: 15), pump(0, 16, 5, left: 40, right: 38, mins: 18),
                pump(1, 6, 0, left: 42, right: 40, mins: 20), pump(1, 10, 15, left: 36, right: 34, mins: 16),
                pump(1, 14, 40, left: 48, right: 44, mins: 21), pump(1, 21, 10, left: 30, right: 32, mins: 14),
                pump(2, 7, 20, left: 40, right: 38, mins: 18), pump(2, 18, 0, left: 44, right: 41, mins: 19),
            ],
            solids: [
                solid(0, 8, 40, "Avocado", category: .fruit, prep: .mashed, portion: .fewBites, preference: .loved),
                solid(0, 12, 50, "Banana", category: .fruit, prep: .puree, portion: .taste, preference: .liked, who: DemoIDs.mom),
                solid(1, 9, 10, "Sweet potato", category: .veg, prep: .puree, portion: .half, preference: .loved),
                solid(1, 17, 20, "Oatmeal", category: .grain, prep: .puree, portion: .fewBites, preference: .neutral, who: DemoIDs.mom),
                solid(2, 11, 0, "Yogurt", category: .dairy, prep: .mashed, portion: .taste, preference: .liked, allergens: [.milk]),
                solid(2, 18, 30, "Peanut butter", category: .legume, prep: .puree, portion: .taste, preference: .neutral, allergens: [.peanut], reaction: .mildRash, who: DemoIDs.mom),
            ],
            sleeps: [
                sleep(0, 7, 20, mins: 42, type: .nap, location: .bassinet, quality: .peaceful),
                sleep(0, 10, 15, mins: 55, type: .nap, location: .contact, quality: .peaceful, who: DemoIDs.dad),
                sleep(0, 13, 40, mins: 38, type: .nap, location: .stroller, quality: .restless),
                sleep(1, 8, 0, mins: 50, type: .nap, location: .bassinet, quality: .peaceful),
                sleep(1, 11, 30, mins: 47, type: .nap, location: .carrier, quality: .fussy, who: DemoIDs.dad),
                sleep(1, 15, 10, mins: 40, type: .nap, location: .crib, quality: .peaceful),
                sleep(1, 20, 30, mins: 180, type: .night, location: .bassinet, quality: .restless),
                sleep(2, 9, 0, mins: 60, type: .nap, location: .contact, quality: .peaceful, who: DemoIDs.dad),
                sleep(2, 19, 45, mins: 210, type: .night, location: .bassinet, quality: .peaceful),
            ],
            growth: [
                growth(24, 10, kg: 3.35, length: 50.2, head: 34.6),
                growth(14, 9, kg: 3.72, length: 51.8, head: 35.4),
                growth(7, 11, kg: 4.05, length: 53.1, head: 36.1),
                growth(0, 8, kg: 4.28, length: 54.0, head: 36.6),
            ],
            activities: [
                activity(0, 8, 10, .tummyTime, mins: 4),
                activity(0, 11, 20, .skinToSkin, mins: 12, who: DemoIDs.mom),
                activity(0, 15, 0, .storyTime, mins: 8),
                activity(1, 9, 30, .tummyTime, mins: 5, who: DemoIDs.mom),
                activity(1, 16, 10, .outdoorWalk, mins: 18),
                activity(1, 19, 0, .bath, mins: 10, who: DemoIDs.mom),
                activity(2, 10, 0, .tummyTime, mins: 6),
                activity(2, 14, 30, .play, mins: 9, who: DemoIDs.mom),
            ],
            health: [
                health(24, 12, 0, type: .vaccine, name: "HepB (Birth)"),
                health(0, 8, 30, type: .vitamin, name: HealthMath.vitaminDName, dosage: HealthMath.vitaminDDosage),
                health(1, 8, 20, type: .vitamin, name: HealthMath.vitaminDName, dosage: HealthMath.vitaminDDosage, who: DemoIDs.dad),
                health(2, 8, 15, type: .vitamin, name: HealthMath.vitaminDName, dosage: HealthMath.vitaminDDosage),
                health(1, 21, 0, type: .temperature, name: "Temperature", temp: 36.8),
                health(0, 18, 40, type: .temperature, name: "Temperature", temp: 37.1, who: DemoIDs.dad),
                health(0, 19, 10, type: .teething, name: "Teething check", tooth: nil),
            ],
            events: [
                FamilyEvent(id: UUID(), familyId: DemoIDs.family, actorId: DemoIDs.dad, actorName: "Alex", kind: "activity_completed", summary: "Alex completed Chest-to-chest tummy time", createdAt: ts(0, 8, 0)),
                FamilyEvent(id: UUID(), familyId: DemoIDs.family, actorId: DemoIDs.mom, actorName: "Sam", kind: "observation_recorded", summary: "Sam observed visual engagement", createdAt: ts(2, 8, 0)),
                FamilyEvent(id: UUID(), familyId: DemoIDs.family, actorId: DemoIDs.mom, actorName: "Sam", kind: "memory_added", summary: "Sam added a memory: First long look", createdAt: ts(2, 7, 0)),
                FamilyEvent(id: UUID(), familyId: DemoIDs.family, actorId: DemoIDs.dad, actorName: "Alex", kind: "lesson_completed", summary: "Alex completed the lesson “Gas, grunting and digestion”", createdAt: ts(1, 21, 0)),
            ],
            invitations: []
        )
    }
}

extension JSONDecoder {
    static let ybab: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let c = try decoder.singleValueContainer()
            let raw = try c.decode(String.self)
            if let date = ISO8601.parse(raw) { return date }
            throw DecodingError.dataCorruptedError(in: c, debugDescription: "Bad date \(raw)")
        }
        return d
    }()
}

extension JSONEncoder {
    static let ybab: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .custom { date, encoder in
            var c = encoder.singleValueContainer()
            try c.encode(ISO8601.string(date))
        }
        return e
    }()
}
