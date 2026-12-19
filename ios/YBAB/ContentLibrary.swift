import Foundation

struct ContentBundle: Codable {
    var urgentBaseline: [String]
    var curriculumDisclaimer: String
    var publishedWeeks: Int
    var totalWeeks: Int
    var curriculum: [CurriculumWeek]
    var lessonCategories: [String: String]
    var lessons: [ParentingLesson]
    var playCategories: [String: String]
    var activities: [ActivityDefinition]
    var skillCategories: [String: String]
    var skills: [DevelopmentalSkill]
    var milestoneCheckpoints: [MilestoneCheckpoint]
    var actEarlyNote: String
    var healthGuides: [HealthGuide]
    var emergencySigns: [String]
    var medicalDisclaimer: String
    var references: [ContentReference]
    var symptomQuestions: [SymptomQuestion]

    static let empty = ContentBundle(
        urgentBaseline: [], curriculumDisclaimer: "", publishedWeeks: 0, totalWeeks: 52,
        curriculum: [], lessonCategories: [:], lessons: [], playCategories: [:], activities: [],
        skillCategories: [:], skills: [], milestoneCheckpoints: [], actEarlyNote: "",
        healthGuides: [], emergencySigns: [], medicalDisclaimer: "", references: [], symptomQuestions: []
    )

    func week(_ n: Int) -> CurriculumWeek? { curriculum.first { $0.week == n } }
    func lesson(_ id: String) -> ParentingLesson? { lessons.first { $0.id == id } }
    func activity(_ id: String) -> ActivityDefinition? { activities.first { $0.id == id } }
    func skill(_ id: String) -> DevelopmentalSkill? { skills.first { $0.id == id } }
    func reference(_ id: String) -> ContentReference? { references.first { $0.id == id } }
    func health(_ id: String) -> HealthGuide? { healthGuides.first { $0.id == id } }
}

struct CurriculumWeek: Codable, Identifiable, Hashable {
    var week: Int
    var status: String
    var chapter: String
    var mascot: String
    var accent: String
    var intro: String
    var skill: WeekSkill?
    var challenge: WeekChallenge?
    var activityIds: [String]
    var lessonIds: [String]
    var references: [String]
    var id: Int { week }
    var isPublished: Bool { status == "published" }
}

struct WeekSkill: Codable, Hashable {
    var skillId: String
    var name: String
    var whyItMatters: String
    var observe: [String]
    var encourage: [String]
    var visualCue: String
    var videoReferences: [String]
}

struct WeekChallenge: Codable, Hashable {
    var title: String
    var description: String
    var whyItMayOccur: String
    var commonSigns: [String]
    var steps: [String]
    var avoid: [String]
    var callPediatrician: [String]
    var urgentSigns: [String]
}

struct ParentingLesson: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var category: String
    var readMinutes: Int
    var cover: String
    var accent: String
    var summary: String
    var explanation: [String]
    var guidance: [String]
    var safety: [String]
    var references: [String]
}

struct ActivityDefinition: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var category: String
    var benefit: String
    var duration: String
    var steps: [String]
    var safety: [String]
    var illustration: String
    var accent: String
}

struct DevelopmentalSkill: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var category: String
    var description: String
    var lookFor: String
}

struct MilestoneCheckpoint: Codable, Hashable {
    var months: Int
    var referenceId: String
    var groups: [MilestoneGroup]
}

struct MilestoneGroup: Codable, Hashable {
    var area: String
    var items: [String]
}

struct HealthGuide: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var illustration: String
    var summary: String
    var oftenNormal: [String]
    var tryAtHome: [String]
    var callPediatrician: [String]
    var seekUrgentCare: [String]
    var references: [String]
}

struct ContentReference: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var publisher: String
    var url: String
    var kind: String
    var verifiedOn: String
}

struct SymptomQuestion: Codable, Identifiable, Hashable {
    var id: String
    var label: String
    var help: String?
    var options: [SymptomOption]
}

struct SymptomOption: Codable, Hashable {
    var value: String
    var label: String
    var level: String
    var reason: String?
}

struct SymptomResult {
    var level: String
    var reasons: [String]
    var urgentReasons: [String]
}

enum ContentLibrary {
    static let shared: ContentBundle = load()

    static func load(from data: Data? = nil) -> ContentBundle {
        let payload: Data?
        if let data { payload = data }
        else if let url = Bundle.main.url(forResource: "content", withExtension: "json") {
            payload = try? Data(contentsOf: url)
        } else {
            payload = nil
        }
        guard let payload, let decoded = try? JSONDecoder().decode(ContentBundle.self, from: payload) else {
            return .empty
        }
        return decoded
    }

    static func evaluateSymptoms(answers: [String: String], ageDays: Int, questions: [SymptomQuestion] = shared.symptomQuestions) -> SymptomResult {
        var reasons: [String] = []
        var urgentReasons: [String] = []
        for q in questions {
            guard let opt = q.options.first(where: { $0.value == answers[q.id] }), opt.level != "ok" else { continue }
            var level = opt.level
            if q.id == "temperature", opt.value == "fever", ageDays < 90 { level = "urgent" }
            if q.id == "abdomen", opt.value == "firm", ["green", "forceful", "more"].contains(answers["vomiting"] ?? "") { level = "urgent" }
            let reason = opt.reason ?? q.label
            if level == "urgent" {
                urgentReasons.append(q.id == "temperature" ? "Fever of 100.4°F+ in a baby under 3 months" : reason)
            } else {
                reasons.append(reason)
            }
        }
        let level = !urgentReasons.isEmpty ? "urgent" : (!reasons.isEmpty ? "call" : "ok")
        return SymptomResult(level: level, reasons: reasons, urgentReasons: urgentReasons)
    }
}
