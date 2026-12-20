import AppIntents
import Foundation

enum FeedKindAppEnum: String, AppEnum {
    case breastMilkBottle
    case formulaBottle
    case nursingLeft
    case nursingRight
    case nursing
    case breastMilk
    case formula

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Feed type")
    static var caseDisplayRepresentations: [FeedKindAppEnum: DisplayRepresentation] = [
        .breastMilkBottle: DisplayRepresentation(title: "Breast Milk Bottle", synonyms: ["breast milk bottle"]),
        .formulaBottle: DisplayRepresentation(title: "Formula Bottle", synonyms: ["formula bottle"]),
        .nursingLeft: DisplayRepresentation(title: "Nursing Left", synonyms: ["nursing left", "left nursing"]),
        .nursingRight: DisplayRepresentation(title: "Nursing Right", synonyms: ["nursing right", "right nursing"]),
        .nursing: DisplayRepresentation(title: "Nursing", synonyms: ["nursing", "nurse"]),
        .breastMilk: DisplayRepresentation(title: "Breast Milk", synonyms: ["breastmilk", "breast milk"]),
        .formula: DisplayRepresentation(title: "Formula", synonyms: ["formula"]),
    ]

    var normalizerKind: String {
        switch self {
        case .breastMilkBottle: return "breast_milk_bottle"
        case .formulaBottle: return "formula_bottle"
        case .nursingLeft: return "nursing left"
        case .nursingRight: return "nursing right"
        case .nursing: return "nursing"
        case .breastMilk: return "breast milk"
        case .formula: return "formula"
        }
    }
}

enum NursingSideAppEnum: String, AppEnum {
    case left, right, both

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Side")
    static var caseDisplayRepresentations: [NursingSideAppEnum: DisplayRepresentation] = [
        .left: DisplayRepresentation(title: "Left", synonyms: ["left"]),
        .right: DisplayRepresentation(title: "Right", synonyms: ["right"]),
        .both: DisplayRepresentation(title: "Both", synonyms: ["both"]),
    ]
}

enum VolumeUnitAppEnum: String, AppEnum {
    case ml, oz

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Unit")
    static var caseDisplayRepresentations: [VolumeUnitAppEnum: DisplayRepresentation] = [
        .ml: DisplayRepresentation(title: "mL", synonyms: ["ml", "millilitre", "millilitres", "milliliter", "milliliters"]),
        .oz: DisplayRepresentation(title: "oz", synonyms: ["oz", "ounce", "ounces"]),
    ]
}

enum DiaperKindAppEnum: String, AppEnum {
    case wet, dirty, mixed, dry

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Diaper type")
    static var caseDisplayRepresentations: [DiaperKindAppEnum: DisplayRepresentation] = [
        .wet: DisplayRepresentation(title: "Wet", synonyms: ["wet", "pee"]),
        .dirty: DisplayRepresentation(title: "Dirty", synonyms: ["dirty", "poop", "poo"]),
        .mixed: DisplayRepresentation(title: "Mixed", synonyms: ["mixed"]),
        .dry: DisplayRepresentation(title: "Dry", synonyms: ["dry"]),
    ]
}

struct LogFeedIntent: AppIntent {
    static var title: LocalizedStringResource = "Log a feed"
    static var description = IntentDescription("Logs a bottle or starts a nursing feed in Little Bean.")
    static var openAppWhenRun = false

    @Parameter(title: "Feed type")
    var feedType: FeedKindAppEnum?

    @Parameter(title: "Side")
    var side: NursingSideAppEnum?

    @Parameter(title: "Amount")
    var amount: Double?

    @Parameter(title: "Unit")
    var unit: VolumeUnitAppEnum?

    @Parameter(title: "Notes")
    var notes: String?

    @Parameter(title: "Start timer", default: false)
    var startTimer: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$feedType) \(\.$amount) \(\.$unit)") {
            \.$side
            \.$notes
            \.$startTimer
        }
    }

    init() {
        startTimer = false
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let savedUnit = FeedPresetStore.savedUnit()
        let defaultMilk = FeedPresetStore.defaultMilkKind()
        var kind = feedType?.normalizerKind
        if kind == nil, amount == nil, side == nil, !startTimer {
            kind = defaultMilk.feedType == .formulaBottle ? "formula" : "breast milk"
        }
        var resolvedAmount = amount
        if resolvedAmount == nil, (kind == nil || feedType == .breastMilk || feedType == .formula || feedType == .breastMilkBottle || feedType == .formulaBottle || feedType == nil), side == nil, !startTimer {
            let presets = FeedPresetStore.presetsMl(unit: savedUnit)
            if let first = presets.dropFirst().first ?? presets.first {
                resolvedAmount = TrackerMath.displayAmount(fromMl: first, unit: savedUnit)
            }
        }
        let normalized = FeedIntentNormalizer.normalize(
            kindRaw: kind,
            sideRaw: side?.rawValue,
            amount: resolvedAmount,
            unitRaw: unit?.rawValue ?? (resolvedAmount != nil && amount == nil ? savedUnit.rawValue : unit?.rawValue),
            notes: notes,
            startTimer: startTimer || side != nil || feedType == .nursing || feedType == .nursingLeft || feedType == .nursingRight,
            savedUnit: savedUnit,
            defaultMilk: defaultMilk
        )
        let result = await IntentLogService.logNormalizedFeed(normalized)
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

struct StartNursingIntent: AppIntent {
    static var title: LocalizedStringResource = "Start a nursing feed"
    static var openAppWhenRun = false

    @Parameter(title: "Side")
    var side: NursingSideAppEnum?

    @Parameter(title: "Feed type")
    var feedType: FeedKindAppEnum?

    @Parameter(title: "Amount")
    var amount: Double?

    @Parameter(title: "Unit")
    var unit: VolumeUnitAppEnum?

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let normalized = FeedIntentNormalizer.normalize(
            kindRaw: feedType?.normalizerKind ?? "nursing",
            sideRaw: side?.rawValue,
            amount: amount,
            unitRaw: unit?.rawValue,
            notes: nil,
            startTimer: true,
            savedUnit: FeedPresetStore.savedUnit(),
            defaultMilk: FeedPresetStore.defaultMilkKind()
        )
        let result = await IntentLogService.logNormalizedFeed(normalized)
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

struct StopFeedTimerIntent: AppIntent {
    static var title: LocalizedStringResource = "Finish feed"
    static var description = IntentDescription("Stops the active feed timer and logs the feed.")
    static var openAppWhenRun = false

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = await IntentLogService.stopFeedTimer()
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

struct LogDiaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Log a diaper"
    static var openAppWhenRun = false

    @Parameter(title: "Diaper type")
    var diaperType: DiaperKindAppEnum?

    @Parameter(title: "Notes")
    var notes: String?

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let type = DiaperIntentNormalizer.resolve(diaperType?.rawValue)
        let result = await IntentLogService.logDiaper(type: type, notes: notes ?? "")
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

enum SleepKindAppEnum: String, AppEnum {
    case nap, night

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Sleep type")
    static var caseDisplayRepresentations: [SleepKindAppEnum: DisplayRepresentation] = [
        .nap: DisplayRepresentation(title: "Nap", synonyms: ["nap"]),
        .night: DisplayRepresentation(title: "Night sleep", synonyms: ["night", "night sleep"]),
    ]
}

struct StartSleepIntent: AppIntent {
    static var title: LocalizedStringResource = "Start sleep"
    static var description = IntentDescription("Starts a nap or night sleep timer in Little Bean.")
    static var openAppWhenRun = false

    @Parameter(title: "Sleep type")
    var sleepType: SleepKindAppEnum?

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = await IntentLogService.startSleep(typeRaw: sleepType?.rawValue ?? "nap")
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

struct EndSleepIntent: AppIntent {
    static var title: LocalizedStringResource = "End sleep"
    static var description = IntentDescription("Stops the active sleep timer and logs the sleep in Little Bean.")
    static var openAppWhenRun = false

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = await IntentLogService.endSleep()
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

struct LogSolidFoodIntent: AppIntent {
    static var title: LocalizedStringResource = "Log a solid meal"
    static var description = IntentDescription("Logs a first food or solid meal in Little Bean.")
    static var openAppWhenRun = false

    @Parameter(title: "Food")
    var foodName: String?

    @Parameter(title: "Notes")
    var notes: String?

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = await IntentLogService.logSolid(foodName: foodName ?? "", notes: notes ?? "")
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

enum ActivityKindAppEnum: String, AppEnum {
    case tummyTime = "tummy_time"
    case bath
    case storyTime = "story_time"
    case outdoorWalk = "outdoor_walk"
    case skinToSkin = "skin_to_skin"
    case play

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Activity")
    static var caseDisplayRepresentations: [ActivityKindAppEnum: DisplayRepresentation] = [
        .tummyTime: DisplayRepresentation(title: "Tummy Time", synonyms: ["tummy time", "tummy"]),
        .bath: DisplayRepresentation(title: "Bath", synonyms: ["bath"]),
        .storyTime: DisplayRepresentation(title: "Story Time", synonyms: ["story", "story time"]),
        .outdoorWalk: DisplayRepresentation(title: "Outdoor Walk", synonyms: ["walk", "outdoor walk"]),
        .skinToSkin: DisplayRepresentation(title: "Skin-to-Skin", synonyms: ["skin to skin", "skin-to-skin"]),
        .play: DisplayRepresentation(title: "Play", synonyms: ["play"]),
    ]
}

struct StartTummyTimeIntent: AppIntent {
    static var title: LocalizedStringResource = "Start tummy time"
    static var description = IntentDescription("Starts a tummy time timer in Little Bean.")
    static var openAppWhenRun = false

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = await IntentLogService.startTummyTime()
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

struct LogActivityIntent: AppIntent {
    static var title: LocalizedStringResource = "Log an activity"
    static var description = IntentDescription("Logs tummy time, bath, story time, a walk, skin-to-skin, or play in Little Bean.")
    static var openAppWhenRun = false

    @Parameter(title: "Activity")
    var activityType: ActivityKindAppEnum?

    @Parameter(title: "Duration (minutes)")
    var durationMinutes: Int?

    @Parameter(title: "Notes")
    var notes: String?

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = await IntentLogService.logActivity(
            typeRaw: activityType?.rawValue ?? "play",
            durationMinutes: durationMinutes,
            notes: notes ?? ""
        )
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}

struct LogPumpIntent: AppIntent {
    static var title: LocalizedStringResource = "Log a pump session"
    static var openAppWhenRun = false

    @Parameter(title: "Amount")
    var amount: Double?

    @Parameter(title: "Left")
    var left: Double?

    @Parameter(title: "Right")
    var right: Double?

    @Parameter(title: "Unit")
    var unit: VolumeUnitAppEnum?

    @Parameter(title: "Duration (minutes)")
    var durationMinutes: Int?

    @Parameter(title: "Notes")
    var notes: String?

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let saved = FeedPresetStore.savedUnit()
        let resolvedUnit = FeedIntentNormalizer.inferUnit(amount: amount ?? left ?? right, unitRaw: unit?.rawValue, savedUnit: saved)
        let result = await IntentLogService.logPump(
            amount: amount,
            left: left,
            right: right,
            unit: resolvedUnit,
            durationMinutes: durationMinutes,
            notes: notes ?? ""
        )
        return .result(dialog: IntentDialog(stringLiteral: result.dialog))
    }
}
