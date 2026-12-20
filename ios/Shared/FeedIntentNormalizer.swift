import Foundation

struct NormalizedFeedIntent: Equatable {
    var feedType: FeedType
    var quantityMl: Double?
    var unit: VolumeUnit
    var startTimer: Bool
    var notes: String
    var displaySummary: String
    var spokenMilk: String
}

enum FeedIntentNormalizer {
    static func inferUnit(amount: Double?, unitRaw: String?, savedUnit: VolumeUnit) -> VolumeUnit {
        if let unitRaw {
            let lowered = unitRaw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if lowered == "oz" || lowered == "ounce" || lowered == "ounces" { return .oz }
            if lowered == "ml" || lowered == "millilitre" || lowered == "millilitres" || lowered == "milliliter" || lowered == "milliliters" {
                return .ml
            }
        }
        if unitRaw == nil, let amount {
            if amount >= 15 { return .ml }
            if amount > 0 { return .oz }
        }
        return savedUnit
    }

    static func resolveFeedType(kindRaw: String?, sideRaw: String?, defaultMilk: BottleMilkKind, startTimer: Bool = false) -> FeedType {
        let kind = (kindRaw ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let side = (sideRaw ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        if kind.contains("formula") && !kind.contains("nurs") { return .formulaBottle }
        if kind.contains("bottle") && kind.contains("formula") { return .formulaBottle }
        if kind.contains("bottle") { return .breastMilkBottle }
        if kind == "breast_milk_bottle" || kind == "breastmilk bottle" { return .breastMilkBottle }
        if kind == "formula_bottle" { return .formulaBottle }

        let wantsNursing = startTimer
            || kind.contains("nurs")
            || kind.contains("left")
            || kind.contains("right")
            || kind.contains("both")
            || !side.isEmpty
        if wantsNursing {
            if side.contains("left") || kind.contains("left") { return .breastNursingLeft }
            if side.contains("right") || kind.contains("right") { return .breastNursingRight }
            return .breastNursingBoth
        }

        if kind.contains("breast") { return .breastMilkBottle }
        if kind.isEmpty { return defaultMilk.feedType }
        return defaultMilk.feedType
    }

    static func quantityMl(amount: Double?, unit: VolumeUnit) -> Double? {
        guard let amount, amount > 0 else { return nil }
        return TrackerMath.millilitres(from: amount, unit: unit)
    }

    static func normalize(
        kindRaw: String?,
        sideRaw: String?,
        amount: Double?,
        unitRaw: String?,
        notes: String?,
        startTimer: Bool,
        savedUnit: VolumeUnit,
        defaultMilk: BottleMilkKind
    ) -> NormalizedFeedIntent {
        let unit = inferUnit(amount: amount, unitRaw: unitRaw, savedUnit: savedUnit)
        var feedType = resolveFeedType(kindRaw: kindRaw, sideRaw: sideRaw, defaultMilk: defaultMilk, startTimer: startTimer)
        let quantity = quantityMl(amount: amount, unit: unit)
        let shouldStart = startTimer || (feedType.isNursing && quantity == nil)
        if shouldStart && feedType.isBottle {
            feedType = {
                let side = (sideRaw ?? "").lowercased()
                if side.contains("left") { return .breastNursingLeft }
                if side.contains("right") { return .breastNursingRight }
                return .breastNursingBoth
            }()
        }
        let summary: String
        if let quantity {
            summary = "\(TrackerMath.compactQuantity(quantity, unit: unit)) \(feedType.shortLabel)"
        } else {
            summary = feedType.label
        }
        return NormalizedFeedIntent(
            feedType: feedType,
            quantityMl: feedType.isBottle ? quantity : quantity,
            unit: unit,
            startTimer: shouldStart && feedType.isNursing,
            notes: notes?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
            displaySummary: summary,
            spokenMilk: feedType.isBottle ? (feedType == .formulaBottle ? "formula" : "breast milk") : "nursing"
        )
    }

    static func feedPayload(from intent: NormalizedFeedIntent, startedAt: Date, endedAt: Date?) -> [String: Any] {
        var row: [String: Any] = [
            "started_at": ISO8601.string(startedAt),
            "feed_type": intent.feedType.rawValue,
            "notes": intent.notes,
        ]
        if let endedAt {
            row["ended_at"] = ISO8601.string(endedAt)
            row["duration_seconds"] = Int(endedAt.timeIntervalSince(startedAt))
        }
        if let quantityMl = intent.quantityMl { row["quantity_ml"] = quantityMl }
        return row
    }

    static func liveActivityDetail(for intent: NormalizedFeedIntent) -> (type: String, detail: String) {
        (intent.feedType.shortLabel, intent.displaySummary)
    }
}

enum DiaperIntentNormalizer {
    static func resolve(_ raw: String?) -> DiaperType {
        let value = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if value.contains("mix") { return .mixed }
        if value.contains("dry") { return .dry }
        if value.contains("dirty") || value.contains("poop") || value.contains("poo") || value.contains("soil") { return .dirty }
        return .wet
    }
}
