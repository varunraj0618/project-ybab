import Foundation

enum FoodCategory: String, Codable, CaseIterable, Identifiable {
    case fruit, veg, grain, protein, dairy, legume, combo
    var id: String { rawValue }
    var label: String {
        switch self {
        case .fruit: return "Fruit"
        case .veg: return "Veg"
        case .grain: return "Grain"
        case .protein: return "Protein"
        case .dairy: return "Dairy"
        case .legume: return "Legume"
        case .combo: return "Combo"
        }
    }
}

enum SolidPreparation: String, Codable, CaseIterable, Identifiable {
    case puree
    case mashed
    case softStripsBLW = "soft_strips_blw"
    case biteSized = "bite_sized"
    case fingerFood = "finger_food"
    var id: String { rawValue }
    var label: String {
        switch self {
        case .puree: return "Purée"
        case .mashed: return "Mashed"
        case .softStripsBLW: return "Soft Strips / BLW"
        case .biteSized: return "Bite-Sized"
        case .fingerFood: return "Finger Food"
        }
    }
}

enum SolidPortion: String, Codable, CaseIterable, Identifiable {
    case taste
    case fewBites = "few_bites"
    case half, full
    var id: String { rawValue }
    var label: String {
        switch self {
        case .taste: return "Taste"
        case .fewBites: return "Few Bites"
        case .half: return "Half"
        case .full: return "Full"
        }
    }
}

enum SolidPreference: String, Codable, CaseIterable, Identifiable {
    case loved, liked, neutral, disliked, refused
    var id: String { rawValue }
    var label: String {
        switch self {
        case .loved: return "Loved It"
        case .liked: return "Liked"
        case .neutral: return "Neutral"
        case .disliked: return "Disliked"
        case .refused: return "Refused"
        }
    }
}

enum TopAllergen: String, Codable, CaseIterable, Identifiable {
    case milk, egg, peanut
    case treeNut = "tree_nut"
    case soy, wheat, sesame, fish, shellfish
    var id: String { rawValue }
    var label: String {
        switch self {
        case .milk: return "Milk"
        case .egg: return "Egg"
        case .peanut: return "Peanut"
        case .treeNut: return "Tree nut"
        case .soy: return "Soy"
        case .wheat: return "Wheat"
        case .sesame: return "Sesame"
        case .fish: return "Fish"
        case .shellfish: return "Shellfish"
        }
    }
}

enum SolidReaction: String, Codable, CaseIterable, Identifiable {
    case none
    case mildRash = "mild_rash"
    case hives, digestive
    case consultDoctor = "consult_doctor"
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none: return "None"
        case .mildRash: return "Mild rash"
        case .hives: return "Hives"
        case .digestive: return "Digestive"
        case .consultDoctor: return "Consult doctor"
        }
    }
    var isFlagged: Bool { self != .none }
}

enum FirstFoodsFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case tried = "Tried"
    case loved = "Loved"
    case wantToTry = "Want to Try"
    case allergens = "Allergens"
    var id: String { rawValue }
}

struct FirstFood: Identifiable, Hashable {
    var id: String { slug }
    var slug: String
    var name: String
    var category: FoodCategory
    var allergens: [TopAllergen]
    var minAgeMonths: Int
    var prep6m: String
    var prep9m: String
    var prep12m: String

    var ageLabel: String { "\(minAgeMonths)m+" }

    func prepGuide(ageMonths: Int) -> String {
        if ageMonths >= 12 { return prep12m }
        if ageMonths >= 9 { return prep9m }
        return prep6m
    }

    func isAppropriate(ageMonths: Int) -> Bool { ageMonths >= minAgeMonths }
}

struct AllergenExposure: Equatable, Identifiable {
    var allergen: TopAllergen
    var count: Int
    var reaction: SolidReaction?
    var id: String { allergen.rawValue }

    var countLabel: String {
        switch count {
        case 0: return "0"
        case 1: return "1st"
        case 2: return "2nd"
        default: return "3rd+"
        }
    }
}

struct SolidsSummary: Equatable {
    var mealsLogged: Int
    var newFoodsTried: Int
    var lovedCount: Int
    var flaggedReactions: Int
}

enum FirstFoodsCatalog {
    static let foods: [FirstFood] = [
        food("avocado", "Avocado", .fruit, [], 6, "Mash ripe avocado or offer a large spear with skin left on one end.", "Soft cubes or spears the baby can pick up.", "Bite-sized pieces mixed into family meals."),
        food("banana", "Banana", .fruit, [], 6, "Mash ripe banana or offer a peeled spear with some peel left as a handle.", "Soft coins or spears.", "Bite-sized slices."),
        food("pear", "Pear", .fruit, [], 6, "Steam until very soft, then purée or mash.", "Soft ripe slices or steamed sticks.", "Bite-sized ripe pieces; peel if tough."),
        food("apple", "Apple", .fruit, [], 6, "Steam or bake until mashable. Never offer raw hard apple.", "Soft cooked slices.", "Thin cooked slices or grated apple; still avoid hard raw chunks."),
        food("mango", "Mango", .fruit, [], 6, "Mash ripe mango or offer a large pit-free spear.", "Soft cubes.", "Bite-sized ripe pieces."),
        food("peach", "Peach", .fruit, [], 6, "Peel and mash ripe peach, or stew until soft.", "Soft peeled slices.", "Bite-sized ripe pieces."),
        food("plum", "Plum", .fruit, [], 6, "Stew and mash ripe plum; remove the pit.", "Soft peeled slices.", "Bite-sized pieces with pit removed."),
        food("apricot", "Apricot", .fruit, [], 6, "Stew and mash; remove the pit.", "Soft slices.", "Bite-sized pieces with pit removed."),
        food("blueberry", "Blueberry", .fruit, [], 6, "Mash or flatten each berry. Whole berries are a choking risk.", "Flattened or quartered berries.", "Quartered berries."),
        food("strawberry", "Strawberry", .fruit, [], 6, "Mash ripe strawberry.", "Small flattened pieces.", "Quartered berries."),
        food("raspberry", "Raspberry", .fruit, [], 6, "Mash; the soft texture is usually easy.", "Whole soft berries if the baby manages texture.", "Whole berries."),
        food("blackberry", "Blackberry", .fruit, [], 6, "Mash ripe berries.", "Halved soft berries.", "Whole or halved berries."),
        food("watermelon", "Watermelon", .fruit, [], 6, "Offer a large seedless spear or mash.", "Seedless spears or cubes.", "Bite-sized seedless pieces."),
        food("cantaloupe", "Cantaloupe", .fruit, [], 6, "Mash ripe melon or offer a large spear.", "Soft cubes or spears.", "Bite-sized pieces."),
        food("honeydew", "Honeydew", .fruit, [], 6, "Mash or offer a large spear.", "Soft cubes.", "Bite-sized pieces."),
        food("kiwi", "Kiwi", .fruit, [], 6, "Mash ripe kiwi.", "Soft slices or cubes.", "Bite-sized pieces."),
        food("papaya", "Papaya", .fruit, [], 6, "Mash ripe papaya; remove seeds.", "Soft cubes.", "Bite-sized pieces."),
        food("pineapple", "Pineapple", .fruit, [], 9, "Wait until 9 months; then offer well-cooked, finely mashed pineapple.", "Soft cooked or very ripe small pieces.", "Bite-sized ripe pieces; fibrous bits can irritate mouths."),
        food("orange", "Orange", .fruit, [], 9, "Wait until 9 months; offer mashed segments with membranes removed.", "Small membrane-free pieces.", "Bite-sized segments without pith or seeds."),
        food("grape", "Grape", .fruit, [], 6, "Quarter lengthwise. Never offer whole grapes.", "Quartered lengthwise.", "Quartered lengthwise."),
        food("cherry", "Cherry", .fruit, [], 9, "Wait until 9 months; pit and quarter.", "Pitted and quartered.", "Pitted and quartered."),
        food("fig", "Fig", .fruit, [], 9, "Mash ripe fig or quarter soft fruit.", "Quartered ripe fig.", "Bite-sized pieces."),
        food("date", "Date", .fruit, [], 9, "Pit and mash into oatmeal; sticky whole dates can gag.", "Tiny mashed bits mixed into food.", "Minced into other foods; avoid sticky clumps."),
        food("prune", "Prune", .fruit, [], 6, "Purée or mash stewed prunes. Helpful when stools are firm.", "Soft minced pieces mixed into food.", "Minced into oatmeal or yogurt."),
        food("sweet-potato", "Sweet potato", .veg, [], 6, "Roast or steam until mashable; purée or offer a large soft spear.", "Soft spears or cubes.", "Bite-sized roasted pieces."),
        food("broccoli", "Broccoli", .veg, [], 6, "Steam florets until very soft; offer a large floret as a handle or mash.", "Soft florets.", "Bite-sized cooked florets."),
        food("carrot", "Carrot", .veg, [], 6, "Steam until mashable. Never offer raw coins.", "Soft cooked sticks.", "Well-cooked bite-sized pieces; still skip raw coins."),
        food("peas", "Peas", .veg, [], 6, "Mash cooked peas.", "Flattened peas.", "Lightly smashed peas."),
        food("green-beans", "Green beans", .veg, [], 6, "Steam until very soft; offer whole beans or mash.", "Soft whole beans.", "Bite-sized cooked pieces."),
        food("zucchini", "Zucchini", .veg, [], 6, "Steam or roast until soft; mash or offer spears.", "Soft spears or cubes.", "Bite-sized cooked pieces."),
        food("yellow-squash", "Yellow squash", .veg, [], 6, "Steam until mashable.", "Soft cubes.", "Bite-sized cooked pieces."),
        food("pumpkin", "Pumpkin", .veg, [], 6, "Roast and mash or purée.", "Soft cubes.", "Bite-sized roasted pieces."),
        food("butternut-squash", "Butternut squash", .veg, [], 6, "Roast until mashable; purée or offer spears.", "Soft cubes or spears.", "Bite-sized roasted pieces."),
        food("cauliflower", "Cauliflower", .veg, [], 6, "Steam florets until very soft.", "Soft florets.", "Bite-sized cooked florets."),
        food("spinach", "Spinach", .veg, [], 6, "Wilt and finely chop into purées or mash.", "Finely chopped wilted spinach in other foods.", "Finely chopped cooked spinach."),
        food("kale", "Kale", .veg, [], 9, "Wait until 9 months; cook until very soft and mince.", "Minced cooked kale mixed into food.", "Finely chopped cooked kale."),
        food("beet", "Beet", .veg, [], 6, "Roast until soft and mash. Expect red stools.", "Soft cubes.", "Bite-sized roasted pieces."),
        food("potato", "Potato", .veg, [], 6, "Boil or bake until mashable; skip added salt.", "Soft cubes.", "Bite-sized cooked pieces."),
        food("cucumber", "Cucumber", .veg, [], 6, "Offer a large peeled spear. Avoid coins.", "Spears with skin peeled.", "Thin sticks; still avoid coins."),
        food("bell-pepper", "Bell pepper", .veg, [], 9, "Wait until 9 months; roast until soft and slice into strips.", "Soft roasted strips.", "Bite-sized cooked pieces."),
        food("asparagus", "Asparagus", .veg, [], 9, "Steam until very soft; offer whole spears.", "Soft spears.", "Bite-sized cooked pieces."),
        food("cabbage", "Cabbage", .veg, [], 9, "Cook until very soft and mince.", "Soft minced cabbage.", "Finely chopped cooked cabbage."),
        food("brussels-sprouts", "Brussels sprouts", .veg, [], 9, "Roast until soft and quarter.", "Quartered soft sprouts.", "Bite-sized roasted pieces."),
        food("corn", "Corn", .veg, [], 9, "Mash cooked kernels or offer corn on the cob as a handle.", "Smashed kernels or cob.", "Smashed kernels; whole kernels can be hard to chew."),
        food("tomato", "Tomato", .veg, [], 9, "Cook and mash, or offer ripe peeled pieces.", "Peeled soft pieces.", "Bite-sized ripe pieces."),
        food("eggplant", "Eggplant", .veg, [], 9, "Roast until very soft and mash or cube.", "Soft cubes.", "Bite-sized roasted pieces."),
        food("parsnip", "Parsnip", .veg, [], 6, "Steam or roast until mashable.", "Soft sticks.", "Bite-sized cooked pieces."),
        food("mushroom", "Mushroom", .veg, [], 9, "Cook thoroughly and mince; never serve raw.", "Soft minced cooked mushroom.", "Bite-sized cooked pieces."),
        food("celery", "Celery", .veg, [], 12, "Wait until 12 months; cook until soft. Raw strings are a choking risk.", "Soft cooked sticks.", "Well-cooked pieces; avoid raw strings."),
        food("oatmeal", "Oatmeal", .grain, [], 6, "Cook iron-fortified oats with breast milk, formula, or water until smooth.", "Thicker oats with soft fruit mixed in.", "Family oatmeal, unsweetened."),
        food("rice-cereal", "Rice cereal", .grain, [], 6, "Mix iron-fortified cereal with milk or formula. Offer other grains too.", "Thicker cereal.", "Soft cooked rice."),
        food("quinoa", "Quinoa", .grain, [], 6, "Cook until very soft and mash slightly.", "Soft quinoa mixed with veg.", "Family quinoa."),
        food("barley", "Barley", .grain, [], 6, "Cook pearl barley until very soft and mash.", "Soft barley in soups.", "Family barley dishes."),
        food("brown-rice", "Brown rice", .grain, [], 6, "Cook until very soft and mash.", "Soft rice mixed with sauce.", "Family rice."),
        food("white-rice", "White rice", .grain, [], 6, "Cook until very soft and mash.", "Soft rice.", "Family rice."),
        food("millet", "Millet", .grain, [], 6, "Cook into a soft porridge.", "Soft millet.", "Family millet."),
        food("cream-of-wheat", "Cream of wheat", .grain, [.wheat], 6, "Cook with milk or formula until smooth. Contains wheat.", "Thicker cereal.", "Family porridge."),
        food("pasta", "Pasta", .grain, [.wheat], 9, "Wait until 9 months; cook until very soft. Large shapes are easier to grab.", "Soft spirals or penne.", "Bite-sized family pasta."),
        food("bread", "Bread", .grain, [.wheat], 9, "Lightly toast so it does not form a doughy ball.", "Toast strips with a thin spread.", "Bite-sized toast."),
        food("toast", "Toast", .grain, [.wheat], 9, "Offer toast strips. Avoid thick sticky spreads.", "Toast fingers.", "Bite-sized toast."),
        food("pancake", "Pancake", .grain, [.wheat, .egg, .milk], 9, "Make mini unsweetened pancakes; cut into strips.", "Strips or small pieces.", "Bite-sized pieces."),
        food("tortilla", "Tortilla", .grain, [.wheat], 9, "Offer a lightly toasted strip. Skip thick wraps that ball up.", "Strips.", "Bite-sized pieces."),
        food("couscous", "Couscous", .grain, [.wheat], 9, "Cook until soft and mix with sauce so it is not dry.", "Soft couscous.", "Family couscous."),
        food("egg", "Egg", .protein, [.egg], 6, "Offer well-cooked scrambled egg, omelette strips, or mashed hard yolk mixed with milk.", "Omelette strips or scrambled pieces.", "Bite-sized cooked egg."),
        food("chicken", "Chicken", .protein, [], 6, "Slow-cook until shreddable; offer a large strip or finely mince into mash.", "Shredded chicken.", "Bite-sized moist chicken."),
        food("turkey", "Turkey", .protein, [], 6, "Cook until moist and shreddable.", "Shredded turkey.", "Bite-sized moist turkey."),
        food("beef", "Beef", .protein, [], 6, "Slow-cook until it shreds; mince into veg mash.", "Shredded beef.", "Bite-sized moist beef."),
        food("pork", "Pork", .protein, [], 9, "Slow-cook until shreddable. Avoid dry chops.", "Shredded pork.", "Bite-sized moist pork."),
        food("lamb", "Lamb", .protein, [], 9, "Slow-cook until shreddable.", "Shredded lamb.", "Bite-sized moist lamb."),
        food("salmon", "Salmon", .protein, [.fish], 6, "Bake until flaky; check carefully for bones. Mash or offer a large flake.", "Flaked salmon.", "Bite-sized flaked salmon, bones removed."),
        food("cod", "Cod", .protein, [.fish], 6, "Bake until flaky; remove every bone.", "Flaked fish.", "Bite-sized flakes, bones removed."),
        food("sardines", "Sardines", .protein, [.fish], 9, "Use boneless canned sardines in water; mash with avocado.", "Mashed sardine on toast.", "Mashed or small flakes."),
        food("tuna", "Tuna", .protein, [.fish], 12, "Wait until 12 months because of mercury. Choose light tuna, not albacore.", "Flaked light tuna.", "Bite-sized light tuna."),
        food("shrimp", "Shrimp", .protein, [.shellfish], 9, "Cook thoroughly and mince or offer a chopped piece. Never serve raw.", "Finely chopped cooked shrimp.", "Bite-sized cooked shrimp."),
        food("tofu", "Tofu", .protein, [.soy], 6, "Use firm tofu; mash or offer strips. Contains soy.", "Soft strips or cubes.", "Bite-sized cubes."),
        food("yogurt", "Yogurt", .dairy, [.milk], 6, "Offer plain whole-milk yogurt. No honey.", "Yogurt with mashed fruit.", "Family plain yogurt."),
        food("cheese", "Cheese", .dairy, [.milk], 6, "Offer pasteurized cheese as a thin strip or grated into food.", "Thin strips or grated cheese.", "Bite-sized pasteurized cheese."),
        food("cottage-cheese", "Cottage cheese", .dairy, [.milk], 6, "Offer small-curd cottage cheese, mashed if needed.", "Small curds.", "Small curds."),
        food("kefir", "Kefir", .dairy, [.milk], 9, "Offer a small cup of plain whole-milk kefir.", "Kefir with mashed fruit.", "Family plain kefir."),
        food("butter", "Butter", .dairy, [.milk], 9, "Use a thin scrape on toast or vegetables.", "Thin spread.", "Thin spread."),
        food("cows-milk", "Cow's milk", .dairy, [.milk], 12, "Wait until 12 months as a drink. Yogurt and cheese can come earlier.", "Whole milk as a drink with meals.", "Whole milk as a drink with meals."),
        food("lentils", "Lentils", .legume, [], 6, "Cook red lentils until they fall apart; mash or purée.", "Soft lentils mixed with veg.", "Family lentil dishes."),
        food("chickpeas", "Chickpeas", .legume, [], 6, "Mash cooked chickpeas. Whole chickpeas can be a choking risk.", "Smashed chickpeas.", "Smashed or halved chickpeas."),
        food("black-beans", "Black beans", .legume, [], 6, "Mash cooked beans.", "Smashed beans.", "Smashed beans."),
        food("kidney-beans", "Kidney beans", .legume, [], 9, "Always cook thoroughly, then mash.", "Smashed beans.", "Smashed beans."),
        food("hummus", "Hummus", .legume, [.sesame], 6, "Offer a thin smear. Traditional hummus contains sesame (tahini).", "Thin spread on toast or veg.", "Thin spread."),
        food("edamame", "Edamame", .legume, [.soy], 9, "Shell and mash cooked edamame. Whole beans can gag.", "Smashed shelled beans.", "Smashed or halved beans."),
        food("peanut-butter", "Peanut butter", .legume, [.peanut], 6, "Thin a smooth peanut butter with milk or water. Never offer a thick spoonful or whole nuts.", "Thin spread on toast or mixed into oatmeal.", "Thin spread; still no whole nuts."),
        food("split-peas", "Split peas", .legume, [], 6, "Cook into a soft mash or soup.", "Soft split peas.", "Family split-pea dishes."),
        food("almond-butter", "Almond butter", .legume, [.treeNut], 6, "Thin smooth almond butter with milk or water. Never offer whole nuts.", "Thin spread.", "Thin spread; still no whole nuts."),
        food("tahini", "Tahini", .combo, [.sesame], 6, "Thin tahini with water and mix into yogurt or oats.", "Thin drizzle mixed into food.", "Thin drizzle."),
        food("oatmeal-banana", "Oatmeal banana", .combo, [], 6, "Stir mashed banana into cooked oats.", "Thicker oats with banana coins.", "Family oatmeal with banana."),
        food("avocado-toast", "Avocado toast", .combo, [.wheat], 9, "Mash avocado on a lightly toasted strip.", "Toast fingers with avocado.", "Bite-sized avocado toast."),
        food("yogurt-berries", "Yogurt berries", .combo, [.milk], 6, "Mix plain yogurt with mashed berries.", "Yogurt with flattened berries.", "Yogurt with quartered berries."),
        food("lentil-soup", "Lentil soup", .combo, [], 6, "Blend or mash a salt-free lentil and vegetable soup.", "Soft chunky soup.", "Family lentil soup, low salt."),
        food("chicken-sweet-potato", "Chicken and sweet potato", .combo, [], 6, "Mash shredded chicken into sweet potato.", "Soft pieces of both.", "Bite-sized pieces of both."),
        food("salmon-peas", "Salmon and peas", .combo, [.fish], 6, "Mash flaked salmon with peas. Check for bones.", "Flaked salmon and smashed peas.", "Bite-sized salmon and peas."),
        food("egg-avocado", "Egg and avocado", .combo, [.egg], 6, "Mash cooked egg with avocado.", "Soft pieces of both.", "Bite-sized pieces of both."),
        food("cheese-omelette", "Cheese omelette", .combo, [.egg, .milk], 6, "Cook a thin omelette and cut into strips.", "Omelette strips.", "Bite-sized omelette."),
        food("peanut-oatmeal", "Peanut oatmeal", .combo, [.peanut], 6, "Stir thinned peanut butter into cooked oats.", "Oats with a thin peanut swirl.", "Family oatmeal with thinned peanut butter."),
    ]

    static var count: Int { foods.count }

    static func food(named raw: String) -> FirstFood? {
        let needle = normalize(raw)
        return foods.first { normalize($0.name) == needle || $0.slug == needle }
    }

    static func search(_ query: String) -> [FirstFood] {
        let needle = normalize(query)
        guard !needle.isEmpty else { return foods }
        return foods.filter {
            normalize($0.name).contains(needle) || $0.slug.contains(needle) || $0.category.rawValue.contains(needle)
        }
    }

    static func suggestedAllergens(for foodName: String) -> [TopAllergen] {
        food(named: foodName)?.allergens ?? []
    }

    static func normalize(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "’", with: "'")
    }

    private static func food(
        _ slug: String,
        _ name: String,
        _ category: FoodCategory,
        _ allergens: [TopAllergen],
        _ minAgeMonths: Int,
        _ prep6m: String,
        _ prep9m: String,
        _ prep12m: String
    ) -> FirstFood {
        FirstFood(
            slug: slug,
            name: name,
            category: category,
            allergens: allergens,
            minAgeMonths: minAgeMonths,
            prep6m: prep6m,
            prep9m: prep9m,
            prep12m: prep12m
        )
    }
}
