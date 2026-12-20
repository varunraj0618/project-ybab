import SwiftUI

struct SolidsTrackerCard: View {
    @EnvironmentObject var store: AppStore
    @Binding var showLogger: Bool
    @Binding var showFirstFoods: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Solids & First Foods").font(.headline).foregroundStyle(YBABTheme.ivory)
                Spacer()
                Text("\(SolidsMath.foodsTriedCount(store.solids)) / 100").font(.subheadline.weight(.semibold)).foregroundStyle(YBABTheme.solids)
            }
            Text("Entering & Loving Solids. Most babies start around 6 months. Demo Mode includes sample meals so you can explore the tracker.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            HStack {
                Button("Log solid meal") { showLogger = true }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .liquidGlassCard(radius: 16, tint: YBABTheme.solids)
                Button("First Foods") { showFirstFoods = true }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .liquidGlassCard(radius: 16, tint: YBABTheme.solids)
            }
            if let last = store.lastSolid {
                Text("Last meal · \(SolidsMath.detail(for: last))")
                    .font(.caption).foregroundStyle(YBABTheme.mist)
            }
        }
        .liquidGlassCard(tint: YBABTheme.solids)
    }
}

struct AllergenTrackerCard: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        let exposures = SolidsMath.allergenExposures(store.solids)
        VStack(alignment: .leading, spacing: 10) {
            Text("Top 9 Allergens").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Exposure count for pediatrician visits. Educational only — not medical advice.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                ForEach(exposures) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.allergen.label).font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
                        Text(item.countLabel).font(.headline).foregroundStyle(YBABTheme.solids)
                        if let reaction = item.reaction {
                            Text(reaction.label)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(YBABTheme.night)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(YBABTheme.rose)
                                .clipShape(Capsule())
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .liquidGlassCard(tint: YBABTheme.solids)
    }
}

struct SolidMealSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    var presetFood: FirstFood? = nil

    @State private var query = ""
    @State private var foodName = ""
    @State private var category: FoodCategory = .fruit
    @State private var preparation: SolidPreparation = .puree
    @State private var portion: SolidPortion = .taste
    @State private var preference: SolidPreference = .liked
    @State private var allergens: Set<TopAllergen> = []
    @State private var reaction: SolidReaction = .none
    @State private var reactionNotes = ""
    @State private var notes = ""
    @State private var loggedAt = Date()

    private var matches: [FirstFood] { Array(FirstFoodsCatalog.search(query).prefix(8)) }
    private var canSave: Bool { !foodName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TextField("Search 100 First Foods or type a custom food", text: $query)
                        .padding(12)
                        .foregroundStyle(YBABTheme.ivory)
                        .liquidGlassCard(radius: 16)
                        .onChange(of: query) { _, next in
                            if foodName.isEmpty || FirstFoodsCatalog.food(named: foodName) != nil {
                                foodName = next
                            }
                        }
                    if !query.isEmpty {
                        ForEach(matches) { food in
                            Button {
                                apply(food)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(food.name).foregroundStyle(YBABTheme.ivory)
                                        Text("\(food.category.label) · \(food.ageLabel)").font(.caption).foregroundStyle(YBABTheme.mist)
                                    }
                                    Spacer()
                                    if !food.allergens.isEmpty {
                                        Text(food.allergens.map(\.label).joined(separator: ", "))
                                            .font(.caption2).foregroundStyle(YBABTheme.honey)
                                    }
                                }
                            }
                            .liquidGlassCard(radius: 14)
                        }
                    }
                    labeled("Food") {
                        TextField("Food name", text: $foodName)
                            .foregroundStyle(YBABTheme.ivory)
                            .onChange(of: foodName) { _, next in
                                if let food = FirstFoodsCatalog.food(named: next) {
                                    category = food.category
                                    allergens = Set(food.allergens)
                                }
                            }
                    }
                    pickerRow("Category", FoodCategory.allCases, selection: $category) { $0.label }
                    pickerRow("Texture", SolidPreparation.allCases, selection: $preparation) { $0.label }
                    pickerRow("Portion", SolidPortion.allCases, selection: $portion) { $0.label }
                    pickerRow("Love rating", SolidPreference.allCases, selection: $preference) { $0.label }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Allergen tags").font(.subheadline.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
                        Text("Suggested from the First Foods library. Educational only.")
                            .font(.caption).foregroundStyle(YBABTheme.mist)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], spacing: 8) {
                            ForEach(TopAllergen.allCases) { allergen in
                                Button(allergen.label) {
                                    if allergens.contains(allergen) { allergens.remove(allergen) }
                                    else { allergens.insert(allergen) }
                                }
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 8).padding(.vertical, 6)
                                .foregroundStyle(allergens.contains(allergen) ? YBABTheme.night : YBABTheme.ivory)
                                .background(allergens.contains(allergen) ? YBABTheme.solids : Color.white.opacity(0.08))
                                .clipShape(Capsule())
                            }
                        }
                    }
                    .liquidGlassCard()
                    pickerRow("Reaction", SolidReaction.allCases, selection: $reaction) { $0.label }
                    if reaction.isFlagged {
                        TextField("Reaction notes", text: $reactionNotes)
                            .padding(12)
                            .foregroundStyle(YBABTheme.ivory)
                            .liquidGlassCard(radius: 16)
                    }
                    DatePicker("When", selection: $loggedAt)
                        .foregroundStyle(YBABTheme.ivory)
                    TextField("Notes (optional)", text: $notes)
                        .padding(12)
                        .foregroundStyle(YBABTheme.ivory)
                        .liquidGlassCard(radius: 16)
                    Button("Save meal") {
                        Task {
                            await store.saveSolid(
                                foodName: foodName.trimmingCharacters(in: .whitespacesAndNewlines),
                                category: category,
                                preparation: preparation,
                                portion: portion,
                                preference: preference,
                                allergens: TopAllergen.allCases.filter { allergens.contains($0) },
                                reaction: reaction,
                                reactionNotes: reactionNotes,
                                notes: notes,
                                loggedAt: loggedAt
                            )
                            dismiss()
                        }
                    }
                    .buttonStyle(PrimaryButton())
                    .disabled(!canSave)
                }
                .padding()
            }
            .ybabScreen()
            .navigationTitle("Log solid meal")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear {
                if let presetFood { apply(presetFood) }
            }
        }
        .presentationDetents([.large])
    }

    private func apply(_ food: FirstFood) {
        foodName = food.name
        query = food.name
        category = food.category
        allergens = Set(food.allergens)
        if store.age.months >= 12 { preparation = .biteSized }
        else if store.age.months >= 9 { preparation = .fingerFood }
        else { preparation = .puree }
    }

    private func labeled(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(YBABTheme.mist)
            content()
        }
        .liquidGlassCard()
    }

    private func pickerRow<T: Hashable & Identifiable>(_ title: String, _ items: [T], selection: Binding<T>, label: @escaping (T) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(items) { item in
                        Button(label(item)) { selection.wrappedValue = item }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .foregroundStyle(selection.wrappedValue == item ? YBABTheme.night : YBABTheme.ivory)
                            .background(selection.wrappedValue == item ? Color.white : Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .liquidGlassCard()
    }
}

struct FirstFoodsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var filter: FirstFoodsFilter = .all
    @State private var query = ""
    @State private var selected: FirstFood?

    private var foods: [FirstFood] {
        let base = SolidsMath.filteredFoods(filter, logs: store.solids)
        let needle = FirstFoodsCatalog.normalize(query)
        guard !needle.isEmpty else { return base }
        return base.filter { FirstFoodsCatalog.normalize($0.name).contains(needle) }
    }

    var body: some View {
        NavigationStack {
            AdaptiveWidthReader { wide, _ in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("\(SolidsMath.foodsTriedCount(store.solids)) / 100 Foods Tried")
                            .font(.title2.bold()).foregroundStyle(YBABTheme.ivory)
                        Text("Safe prep guidance is educational only. Watch baby closely and follow your pediatrician.")
                            .font(.caption).foregroundStyle(YBABTheme.mist)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(FirstFoodsFilter.allCases) { item in
                                    Button(item.rawValue) { filter = item }
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 10).padding(.vertical, 6)
                                        .foregroundStyle(filter == item ? YBABTheme.night : YBABTheme.ivory)
                                        .background(filter == item ? Color.white : Color.white.opacity(0.08))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        TextField("Search foods", text: $query)
                            .padding(12)
                            .foregroundStyle(YBABTheme.ivory)
                            .liquidGlassCard(radius: 16)
                        LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                            ForEach(foods) { food in
                                foodRow(food)
                            }
                        }
                    }
                    .padding()
                    .padding(.bottom, 24)
                }
            }
            .ybabScreen()
            .navigationTitle("First Foods")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            .sheet(item: $selected) { food in
                SolidMealSheet(presetFood: food)
            }
        }
    }

    private func foodRow(_ food: FirstFood) -> some View {
        let tried = SolidsMath.isTried(food, logs: store.solids)
        let loved = SolidsMath.isLoved(food, logs: store.solids)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(food.name).font(.headline).foregroundStyle(YBABTheme.ivory)
                Spacer()
                Text(food.ageLabel).font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.honey)
            }
            Text("\(food.category.label)\(food.allergens.isEmpty ? "" : " · " + food.allergens.map(\.label).joined(separator: ", "))")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            Text(food.prepGuide(ageMonths: store.age.months))
                .font(.caption).foregroundStyle(YBABTheme.ivory)
            HStack {
                Text(loved ? "Loved" : (tried ? "Tried" : "Want to try"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(loved ? YBABTheme.solids : YBABTheme.mist)
                Spacer()
                Button("Log") { selected = food }
                    .font(.caption.weight(.semibold))
            }
        }
        .liquidGlassCard(tint: tried ? YBABTheme.solids : nil)
    }
}
