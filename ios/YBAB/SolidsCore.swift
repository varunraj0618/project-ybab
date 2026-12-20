import Foundation

enum SolidsMath {
    static func uniqueFoodsTried(_ logs: [SolidLog]) -> Set<String> {
        Set(logs.map { FirstFoodsCatalog.normalize($0.foodName) })
    }

    static func foodsTriedCount(_ logs: [SolidLog]) -> Int {
        let catalogNames = Set(FirstFoodsCatalog.foods.map { FirstFoodsCatalog.normalize($0.name) })
        return uniqueFoodsTried(logs).intersection(catalogNames).count
    }

    static func logs(for food: FirstFood, in logs: [SolidLog]) -> [SolidLog] {
        let name = FirstFoodsCatalog.normalize(food.name)
        return logs.filter { FirstFoodsCatalog.normalize($0.foodName) == name }
    }

    static func isTried(_ food: FirstFood, logs: [SolidLog]) -> Bool {
        !Self.logs(for: food, in: logs).isEmpty
    }

    static func isLoved(_ food: FirstFood, logs: [SolidLog]) -> Bool {
        Self.logs(for: food, in: logs).contains { $0.preference == .loved }
    }

    static func filteredFoods(_ filter: FirstFoodsFilter, logs: [SolidLog]) -> [FirstFood] {
        switch filter {
        case .all: return FirstFoodsCatalog.foods
        case .tried: return FirstFoodsCatalog.foods.filter { isTried($0, logs: logs) }
        case .loved: return FirstFoodsCatalog.foods.filter { isLoved($0, logs: logs) }
        case .wantToTry: return FirstFoodsCatalog.foods.filter { !isTried($0, logs: logs) }
        case .allergens: return FirstFoodsCatalog.foods.filter { !$0.allergens.isEmpty }
        }
    }

    static func allergenExposures(_ logs: [SolidLog]) -> [AllergenExposure] {
        TopAllergen.allCases.map { allergen in
            let hits = logs.filter { $0.allergens.contains(allergen) }
            let worst = hits.map(\.reaction).filter(\.isFlagged).max(by: { rank($0) < rank($1) })
            return AllergenExposure(allergen: allergen, count: hits.count, reaction: worst)
        }
    }

    static func summary(logs: [SolidLog], newFoodsSince: Date? = nil) -> SolidsSummary {
        let scoped = newFoodsSince.map { start in logs.filter { $0.loggedAt >= start } } ?? logs
        let loved = scoped.filter { $0.preference == .loved }.count
        let flagged = scoped.filter { $0.reaction.isFlagged }.count
        let newFoods: Int
        if let start = newFoodsSince {
            let earlier = Set(logs.filter { $0.loggedAt < start }.map { FirstFoodsCatalog.normalize($0.foodName) })
            let now = Set(scoped.map { FirstFoodsCatalog.normalize($0.foodName) })
            newFoods = now.subtracting(earlier).count
        } else {
            newFoods = uniqueFoodsTried(scoped).count
        }
        return SolidsSummary(
            mealsLogged: scoped.count,
            newFoodsTried: newFoods,
            lovedCount: loved,
            flaggedReactions: flagged
        )
    }

    static func detail(for log: SolidLog) -> String {
        var bits = [log.foodName, log.preparation.label, log.portion.label, log.preference.label]
        if log.reaction.isFlagged { bits.append(log.reaction.label) }
        return bits.joined(separator: " · ")
    }

    private static func rank(_ reaction: SolidReaction) -> Int {
        switch reaction {
        case .none: return 0
        case .mildRash: return 1
        case .digestive: return 2
        case .hives: return 3
        case .consultDoctor: return 4
        }
    }
}
