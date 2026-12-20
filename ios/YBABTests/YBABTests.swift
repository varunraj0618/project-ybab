import XCTest

final class YBABTests: XCTestCase {
    func testAgeWeekAndCorrectedAge() {
        let age = AgeMath.calculateAge(dateOfBirth: "2026-11-25", today: AgeMath.parseDate("2026-12-19"))
        XCTAssertEqual(age.days, 24)
        XCTAssertEqual(age.week, 4)

        let corrected = AgeMath.calculateAge(
            dateOfBirth: "2026-11-25",
            today: AgeMath.parseDate("2026-12-19"),
            dueDate: "2026-12-09",
            useCorrected: true
        )
        XCTAssertTrue(corrected.usingCorrected)
        XCTAssertEqual(corrected.bornEarlyDays, 14)
        XCTAssertEqual(corrected.correctedDays, 10)
        XCTAssertEqual(corrected.week, 2)
    }

    func testTrackerMathUnits() {
        XCTAssertEqual(TrackerMath.displayQuantity(60, unit: .ml), "60 mL")
        XCTAssertTrue(TrackerMath.displayQuantity(59.147, unit: .oz).contains("oz"))
        XCTAssertEqual(TrackerMath.formatDuration(125), "2m")
        XCTAssertEqual(TrackerMath.compactQuantity(90, unit: .ml), "90 mL")
        XCTAssertEqual(TrackerMath.compactQuantity(TrackerMath.millilitres(from: 3, unit: .oz), unit: .oz), "3 oz")
    }

    func testVolumeSnappingUnitConversionAndPresetSelection() {
        XCTAssertEqual(VolumeEntryMath.snap(92, unit: .ml), 90)
        XCTAssertEqual(VolumeEntryMath.snap(93, unit: .ml), 95)
        XCTAssertEqual(VolumeEntryMath.snap(3.2, unit: .oz), 3.0)
        XCTAssertEqual(VolumeEntryMath.snap(3.3, unit: .oz), 3.5)
        XCTAssertEqual(VolumeEntryMath.normalize(-10, unit: .ml), 0)
        XCTAssertEqual(VolumeEntryMath.normalize(340, unit: .ml), 300)
        XCTAssertEqual(VolumeEntryMath.normalize(12, unit: .oz), 10)
        XCTAssertEqual(VolumeEntryMath.sliderRange(unit: .ml), 0...300)
        XCTAssertEqual(VolumeEntryMath.sliderRange(unit: .oz), 0...10)
        XCTAssertEqual(VolumeEntryMath.step(for: .ml), 5)
        XCTAssertEqual(VolumeEntryMath.step(for: .oz), 0.5)

        XCTAssertEqual(VolumeEntryMath.convertDisplay(90, from: .ml, to: .oz), 3.0)
        XCTAssertEqual(VolumeEntryMath.convertDisplay(3, from: .oz, to: .ml), 90)
        XCTAssertEqual(VolumeEntryMath.displayAmount(fromMl: 90, unit: .oz), 3.0)
        XCTAssertEqual(VolumeEntryMath.millilitres(fromDisplay: 3, unit: .oz), TrackerMath.millilitres(from: 3, unit: .oz), accuracy: 0.001)

        XCTAssertEqual(VolumeEntryMath.nudge(90, steps: 1, unit: .ml), 95)
        XCTAssertEqual(VolumeEntryMath.nudge(3, steps: -1, unit: .oz), 2.5)
        XCTAssertEqual(VolumeEntryMath.nudge(0, steps: -1, unit: .ml), 0)
        XCTAssertEqual(VolumeEntryMath.nudge(300, steps: 1, unit: .ml), 300)

        let mlPresets = [60.0, 90.0, 120.0]
        XCTAssertEqual(VolumeEntryMath.matchingPreset(amount: 90, presets: mlPresets, unit: .ml), 90)
        XCTAssertNil(VolumeEntryMath.matchingPreset(amount: 95, presets: mlPresets, unit: .ml))
        XCTAssertTrue(VolumeEntryMath.isPresetActive(90, amount: 90, presets: mlPresets, unit: .ml))
        XCTAssertFalse(VolumeEntryMath.isPresetActive(60, amount: 90, presets: mlPresets, unit: .ml))
        XCTAssertEqual(VolumeEntryMath.applyingPreset(120, unit: .ml, presets: mlPresets), 120)

        let ozPresets = [2.0, 3.0, 4.0]
        XCTAssertEqual(VolumeEntryMath.matchingPreset(amount: 3.0, presets: ozPresets, unit: .oz), 3.0)
        XCTAssertEqual(VolumeEntryMath.primaryReadout(90, unit: .ml), "90 mL")
        XCTAssertEqual(VolumeEntryMath.primaryReadout(3, unit: .oz), "3 oz")
        XCTAssertEqual(VolumeEntryMath.primaryReadout(2.5, unit: .oz), "2.5 oz")
        XCTAssertTrue(VolumeEntryMath.secondaryReadout(90, unit: .ml).contains("oz"))
        XCTAssertTrue(VolumeEntryMath.secondaryReadout(3, unit: .oz).contains("mL"))

        XCTAssertEqual(VolumeEntryMath.sliderMax(unit: .ml, presets: [60, 90, 120, 360]), 360)
        XCTAssertEqual(VolumeEntryMath.displayAmount(fromMl: 450, unit: .ml), 450)
        XCTAssertEqual(VolumeEntryMath.sliderMax(unit: .ml, current: 450), 450)

        let suite = "ybab.tests.volume.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        XCTAssertEqual(VolumeEntryMath.configuredPresets(unit: .ml, defaults: defaults), [60, 90, 120])
        XCTAssertEqual(VolumeEntryMath.configuredPresets(unit: .oz, defaults: defaults), [2, 3, 4])
        FeedPresetStore.saveDisplayAmounts([70, 100, 130, 150], unit: .ml, defaults: defaults)
        XCTAssertEqual(VolumeEntryMath.configuredPresets(unit: .ml, defaults: defaults), [70, 100, 130, 150])
        XCTAssertEqual(VolumeEntryMath.matchingPreset(amount: 150, presets: VolumeEntryMath.configuredPresets(unit: .ml, defaults: defaults), unit: .ml), 150)
        defaults.removePersistentDomain(forName: suite)
    }

    func testFeedPresetDefaultsPersistenceAndConversion() {
        let suite = "ybab.tests.presets.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)

        XCTAssertEqual(FeedPresetStore.presetsMl(unit: .ml, defaults: defaults), [60, 90, 120])
        XCTAssertEqual(FeedPresetStore.pillLabels(unit: .ml, defaults: defaults), ["+60 mL", "+90 mL", "+120 mL"])
        XCTAssertEqual(FeedPresetStore.pillLabels(unit: .oz, defaults: defaults), ["+2 oz", "+3 oz", "+4 oz"])

        FeedPresetStore.saveDisplayAmounts([70, 100, 130, 160], unit: .ml, defaults: defaults)
        XCTAssertEqual(FeedPresetStore.presetsMl(unit: .ml, defaults: defaults), [70, 100, 130, 160])

        FeedPresetStore.saveDisplayAmounts([2.5, 3.5, 4.5], unit: .oz, defaults: defaults)
        let ozMl = FeedPresetStore.presetsMl(unit: .oz, defaults: defaults)
        XCTAssertEqual(ozMl.count, 3)
        XCTAssertEqual(TrackerMath.compactQuantity(ozMl[0], unit: .oz), "2.5 oz")
        XCTAssertEqual(FeedPresetStore.defaultMilkKind(defaults: defaults), .breastMilk)
        FeedPresetStore.setDefaultMilkKind(.formula, defaults: defaults)
        XCTAssertEqual(FeedPresetStore.defaultMilkKind(defaults: defaults), .formula)

        defaults.removePersistentDomain(forName: suite)
    }

    func testSiriFeedNormalizationAndPayload() {
        XCTAssertEqual(FeedIntentNormalizer.inferUnit(amount: 90, unitRaw: nil, savedUnit: .ml), .ml)
        XCTAssertEqual(FeedIntentNormalizer.inferUnit(amount: 3, unitRaw: nil, savedUnit: .ml), .oz)
        XCTAssertEqual(FeedIntentNormalizer.inferUnit(amount: 90, unitRaw: "oz", savedUnit: .ml), .oz)

        let bottle = FeedIntentNormalizer.normalize(
            kindRaw: "breastmilk",
            sideRaw: nil,
            amount: 90,
            unitRaw: "ml",
            notes: nil,
            startTimer: false,
            savedUnit: .ml,
            defaultMilk: .breastMilk
        )
        XCTAssertEqual(bottle.feedType, .breastMilkBottle)
        XCTAssertEqual(bottle.quantityMl, 90)
        XCTAssertFalse(bottle.startTimer)
        let payload = FeedIntentNormalizer.feedPayload(from: bottle, startedAt: Date(timeIntervalSince1970: 1_700_000_000), endedAt: nil)
        XCTAssertEqual(payload["feed_type"] as? String, "breast_milk_bottle")
        XCTAssertEqual(payload["quantity_ml"] as? Double, 90)

        let nursing = FeedIntentNormalizer.normalize(
            kindRaw: "breastmilk",
            sideRaw: "right",
            amount: 90,
            unitRaw: "ml",
            notes: "night",
            startTimer: true,
            savedUnit: .ml,
            defaultMilk: .breastMilk
        )
        XCTAssertEqual(nursing.feedType, .breastNursingRight)
        XCTAssertTrue(nursing.startTimer)
        XCTAssertEqual(nursing.quantityMl, 90)
        let live = FeedIntentNormalizer.liveActivityDetail(for: bottle)
        XCTAssertEqual(live.type, "Breast Milk")
        XCTAssertTrue(live.detail.contains("90 mL"))
        XCTAssertEqual(DiaperIntentNormalizer.resolve("pee"), .wet)
        XCTAssertEqual(DiaperIntentNormalizer.resolve("poop"), .dirty)
    }

    func testOfflineAndDemoQueueFallback() {
        let suite = "ybab.tests.queue.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)

        let feed = PendingTrackerLog.feed(type: .breastMilkBottle, startedAt: Date(), quantityMl: 90, notes: "")
        PendingLogQueue.enqueue(feed, defaults: defaults)
        XCTAssertEqual(PendingLogQueue.unsynced(defaults: defaults).count, 1)
        XCTAssertEqual(PendingLogQueue.unsynced(defaults: defaults).first?.quantityMl, 90)
        XCTAssertEqual(PendingLogQueue.unsynced(defaults: defaults).first?.feedType, "breast_milk_bottle")

        PendingLogQueue.enqueue(.diaper(type: .wet, changedAt: Date(), notes: "night"), defaults: defaults)
        XCTAssertEqual(PendingLogQueue.load(defaults: defaults).count, 2)

        PendingLogQueue.markUploaded(id: feed.id, defaults: defaults)
        XCTAssertEqual(PendingLogQueue.unsynced(defaults: defaults).count, 1)
        XCTAssertEqual(PendingLogQueue.unsynced(defaults: defaults).first?.kind, .diaper)

        defaults.set(true, forKey: TrackerRuntimeStore.demoKey)
        XCTAssertTrue(defaults.bool(forKey: "ybab.ios.demoMode"))
        PendingLogQueue.clear(defaults: defaults)
        XCTAssertTrue(PendingLogQueue.load(defaults: defaults).isEmpty)
        defaults.removePersistentDomain(forName: suite)
    }

    func testSymptomFeverUnderThreeMonthsIsUrgent() {
        let questions = [
            SymptomQuestion(id: "temperature", label: "Temperature", help: nil, options: [
                SymptomOption(value: "fever", label: "Fever", level: "call", reason: "Fever")
            ])
        ]
        let young = ContentLibrary.evaluateSymptoms(answers: ["temperature": "fever"], ageDays: 20, questions: questions)
        XCTAssertEqual(young.level, "urgent")
        let older = ContentLibrary.evaluateSymptoms(answers: ["temperature": "fever"], ageDays: 120, questions: questions)
        XCTAssertEqual(older.level, "call")
    }

    func testAdaptiveWideBreakpoint() {
        XCTAssertFalse(AdaptiveLayout.isWide(sizeClass: .compact, width: 390))
        XCTAssertTrue(AdaptiveLayout.isWide(sizeClass: .regular, width: 390))
        XCTAssertTrue(AdaptiveLayout.isWide(sizeClass: .compact, width: 820))
    }

    func testBundledCurriculumLoadsWhenPresent() throws {
        let url = Bundle(for: YBABTests.self).url(forResource: "content", withExtension: "json")
            ?? Bundle.main.url(forResource: "content", withExtension: "json")
        guard let url else { return }
        let bundle = ContentLibrary.load(from: try Data(contentsOf: url))
        XCTAssertEqual(bundle.curriculum.count, 52)
        XCTAssertEqual(bundle.publishedWeeks, 20)
        XCTAssertEqual(bundle.lessons.count, 24)
        XCTAssertEqual(bundle.skills.count, 20)
        XCTAssertEqual(bundle.activities.count, 20)
        XCTAssertEqual(bundle.week(1)?.chapter, "The Newcomer")
        XCTAssertEqual(bundle.week(20)?.chapter, "The Seeker")
        XCTAssertEqual(bundle.week(21)?.status, "planned")
    }

    func testWakeWindowAcrossBabyAges() {
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 24, ageMonths: 0).minMinutes, 45)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 24, ageMonths: 0).maxMinutes, 60)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 56, ageMonths: 1).ageLabel, "0–8 weeks")
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 70, ageMonths: 2).minMinutes, 60)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 70, ageMonths: 2).maxMinutes, 90)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 140, ageMonths: 4).minMinutes, 90)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 140, ageMonths: 5).maxMinutes, 120)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 200, ageMonths: 6).minMinutes, 120)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 200, ageMonths: 7).maxMinutes, 150)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 270, ageMonths: 9).minMinutes, 150)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 270, ageMonths: 10).maxMinutes, 210)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 360, ageMonths: 12).minMinutes, 180)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 400, ageMonths: 14).maxMinutes, 240)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 480, ageMonths: 16).minMinutes, 240)
        XCTAssertEqual(SleepMath.wakeWindow(ageDays: 480, ageMonths: 16).maxMinutes, 330)

        let newborn = SleepMath.wakeWindow(dateOfBirth: "2026-11-26", today: AgeMath.parseDate("2026-12-20"))
        XCTAssertEqual(newborn.minMinutes, 45)
        XCTAssertEqual(newborn.maxMinutes, 60)
    }

    func testNapWindowPredictionCopy() {
        let ended = Date(timeIntervalSince1970: 1_700_000_000)
        let sleep = SleepLog(
            id: UUID(), familyId: UUID(), babyId: UUID(), loggedBy: nil,
            startedAt: ended.addingTimeInterval(-40 * 60), endedAt: ended, durationMinutes: 40,
            sleepType: .nap, location: .bassinet, quality: .peaceful, notes: "", createdAt: ended
        )
        let soon = SleepMath.predictNapWindow(
            dateOfBirth: "2026-11-26",
            sleeps: [sleep],
            now: ended.addingTimeInterval(10 * 60)
        )
        XCTAssertTrue(soon.headline.contains("Ideal nap window in"))
        XCTAssertFalse(soon.isSleeping)

        let ready = SleepMath.predictNapWindow(
            dateOfBirth: "2026-11-26",
            sleeps: [sleep],
            now: ended.addingTimeInterval(50 * 60)
        )
        XCTAssertEqual(ready.headline, "Ready for nap now")

        let active = SleepLog(
            id: UUID(), familyId: UUID(), babyId: UUID(), loggedBy: nil,
            startedAt: ended, endedAt: nil, durationMinutes: nil,
            sleepType: .nap, location: nil, quality: nil, notes: "", createdAt: ended
        )
        let sleeping = SleepMath.predictNapWindow(dateOfBirth: "2026-11-26", sleeps: [sleep, active], now: ended.addingTimeInterval(5 * 60))
        XCTAssertEqual(sleeping.headline, "Sleeping now")
        XCTAssertTrue(sleeping.isSleeping)
    }

    func testFirstFoodsCatalogAndAllergenExposure() {
        XCTAssertEqual(FirstFoodsCatalog.count, 100)
        XCTAssertEqual(Set(FirstFoodsCatalog.foods.map(\.slug)).count, 100)
        XCTAssertEqual(FirstFoodsCatalog.food(named: "Avocado")?.category, .fruit)
        XCTAssertEqual(FirstFoodsCatalog.suggestedAllergens(for: "Peanut butter"), [.peanut])
        XCTAssertEqual(FirstFoodsCatalog.suggestedAllergens(for: "Yogurt"), [.milk])
        XCTAssertEqual(FirstFoodsCatalog.food(named: "Salmon")?.allergens, [.fish])
        XCTAssertTrue(FirstFoodsCatalog.search("oat").contains { $0.name == "Oatmeal" })
        XCTAssertEqual(TopAllergen.allCases.count, 9)
        XCTAssertTrue(FirstFoodsCatalog.food(named: "Tuna")?.prepGuide(ageMonths: 6).contains("12 months") == true)

        let family = UUID()
        let baby = UUID()
        func meal(_ name: String, allergens: [TopAllergen], preference: SolidPreference, reaction: SolidReaction, at: Date) -> SolidLog {
            SolidLog(
                id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: at,
                foodName: name, foodCategory: FirstFoodsCatalog.food(named: name)?.category ?? .combo,
                preparation: .puree, portion: .taste, preference: preference, allergens: allergens,
                reaction: reaction, reactionNotes: "", notes: "", createdAt: at
            )
        }
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let logs = [
            meal("Yogurt", allergens: [.milk], preference: .liked, reaction: .none, at: t0),
            meal("Yogurt", allergens: [.milk], preference: .loved, reaction: .none, at: t0.addingTimeInterval(3600)),
            meal("Peanut butter", allergens: [.peanut], preference: .neutral, reaction: .mildRash, at: t0.addingTimeInterval(7200)),
            meal("Avocado", allergens: [], preference: .loved, reaction: .none, at: t0.addingTimeInterval(8000)),
        ]
        XCTAssertEqual(SolidsMath.foodsTriedCount(logs), 3)
        let exposures = SolidsMath.allergenExposures(logs)
        XCTAssertEqual(exposures.first { $0.allergen == .milk }?.countLabel, "2nd")
        XCTAssertEqual(exposures.first { $0.allergen == .peanut }?.countLabel, "1st")
        XCTAssertEqual(exposures.first { $0.allergen == .peanut }?.reaction, .mildRash)
        XCTAssertEqual(exposures.first { $0.allergen == .egg }?.countLabel, "0")
        XCTAssertEqual(SolidsMath.filteredFoods(.loved, logs: logs).map(\.name).sorted(), ["Avocado", "Yogurt"])
        XCTAssertTrue(SolidsMath.filteredFoods(.allergens, logs: logs).allSatisfy { !$0.allergens.isEmpty })
        XCTAssertFalse(SolidsMath.filteredFoods(.wantToTry, logs: logs).contains { $0.name == "Avocado" })
    }

    func testSolidMealPreferenceAndReactionAggregation() {
        let family = UUID()
        let baby = UUID()
        let start = Date(timeIntervalSince1970: 1_700_100_000)
        let logs = [
            SolidLog(id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: start.addingTimeInterval(-86400), foodName: "Banana", foodCategory: .fruit, preparation: .puree, portion: .taste, preference: .liked, allergens: [], reaction: .none, reactionNotes: "", notes: "", createdAt: start),
            SolidLog(id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: start, foodName: "Banana", foodCategory: .fruit, preparation: .mashed, portion: .fewBites, preference: .loved, allergens: [], reaction: .none, reactionNotes: "", notes: "", createdAt: start),
            SolidLog(id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: start.addingTimeInterval(60), foodName: "Egg", foodCategory: .protein, preparation: .mashed, portion: .taste, preference: .refused, allergens: [.egg], reaction: .hives, reactionNotes: "Watch", notes: "", createdAt: start),
            SolidLog(id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: start.addingTimeInterval(120), foodName: "Pear", foodCategory: .fruit, preparation: .puree, portion: .half, preference: .loved, allergens: [], reaction: .none, reactionNotes: "", notes: "", createdAt: start),
        ]
        let day = SolidsMath.summary(logs: logs, newFoodsSince: start)
        XCTAssertEqual(day.mealsLogged, 3)
        XCTAssertEqual(day.newFoodsTried, 2)
        XCTAssertEqual(day.lovedCount, 2)
        XCTAssertEqual(day.flaggedReactions, 1)
        XCTAssertTrue(SolidsMath.detail(for: logs[2]).contains("Hives"))
    }

    func testSleepDurationAndSummary() {
        let family = UUID()
        let baby = UUID()
        let start = Date(timeIntervalSince1970: 1_700_200_000)
        let nap = SleepLog(
            id: UUID(), familyId: family, babyId: baby, loggedBy: nil,
            startedAt: start, endedAt: start.addingTimeInterval(45 * 60), durationMinutes: 45,
            sleepType: .nap, location: .crib, quality: .peaceful, notes: "", createdAt: start
        )
        let night = SleepLog(
            id: UUID(), familyId: family, babyId: baby, loggedBy: nil,
            startedAt: start.addingTimeInterval(8 * 3600), endedAt: start.addingTimeInterval(11 * 3600), durationMinutes: nil,
            sleepType: .night, location: .bassinet, quality: .restless, notes: "", createdAt: start
        )
        let active = SleepLog(
            id: UUID(), familyId: family, babyId: baby, loggedBy: nil,
            startedAt: start.addingTimeInterval(12 * 3600), endedAt: nil, durationMinutes: nil,
            sleepType: .nap, location: nil, quality: nil, notes: "", createdAt: start
        )
        XCTAssertEqual(SleepMath.durationMinutes(startedAt: night.startedAt, endedAt: night.endedAt, stored: night.durationMinutes), 180)
        XCTAssertEqual(nap.resolvedDurationMinutes, 45)
        let summary = SleepMath.summary(logs: [nap, night, active], now: start.addingTimeInterval(13 * 3600))
        XCTAssertEqual(summary.totalMinutes, 225)
        XCTAssertEqual(summary.napCount, 1)
        XCTAssertEqual(summary.nightCount, 1)
        XCTAssertEqual(summary.longestStretchMinutes, 180)
        XCTAssertEqual(summary.sessionCount, 2)
        XCTAssertEqual(SleepMath.formatMinutes(45), "45m")
        XCTAssertTrue(SleepMath.detail(for: night).contains("Night sleep"))
        XCTAssertEqual(SleepMath.activeSleep([nap, active])?.id, active.id)
    }

    func testGrowthUnitConversions() {
        XCTAssertEqual(GrowthMath.kilograms(lb: 8, oz: 0), 8 * GrowthMath.kgPerLb, accuracy: 0.0001)
        let pair = GrowthMath.poundsOunces(fromKg: GrowthMath.kilograms(lb: 7, oz: 8))
        XCTAssertEqual(pair.lb, 7)
        XCTAssertEqual(pair.oz, 8, accuracy: 0.05)
        XCTAssertEqual(GrowthMath.centimeters(fromInches: 20), 50.8, accuracy: 0.0001)
        XCTAssertEqual(GrowthMath.inches(fromCm: 50.8), 20, accuracy: 0.0001)
        XCTAssertEqual(GrowthMath.cm(from: 20, unit: .inches), 50.8, accuracy: 0.0001)
        XCTAssertEqual(GrowthMath.kg(from: 4.2, unit: .kg), 4.2, accuracy: 0.0001)
        XCTAssertTrue(GrowthMath.displayWeight(3.35, unit: .kg).contains("kg"))
        XCTAssertTrue(GrowthMath.displayWeight(3.35, unit: .lbOz).contains("lb"))
        XCTAssertTrue(GrowthMath.displayLength(50.8, unit: .inches).contains("in"))
        XCTAssertEqual(GrowthMath.celsius(fromFahrenheit: 98.6), 37.0, accuracy: 0.05)
        XCTAssertEqual(GrowthMath.fahrenheit(fromCelsius: 38.0), 100.4, accuracy: 0.05)
        XCTAssertEqual(GrowthMath.celsius(from: 100.4, unit: .fahrenheit), 38.0, accuracy: 0.05)
        XCTAssertTrue(GrowthMath.isFever(38.0))
        XCTAssertTrue(GrowthMath.isFever(GrowthMath.celsius(fromFahrenheit: 100.4)))
        XCTAssertFalse(GrowthMath.isFever(37.0))
        XCTAssertTrue(GrowthMath.displayTemperature(38.0, unit: .fahrenheit).contains("100.4"))
    }

    func testWHOPercentileInterpolation() {
        XCTAssertEqual(WHOGrowthData.weightBoys.count, 25)
        XCTAssertEqual(WHOGrowthData.row(metric: .weight, sex: .boy, month: 0)[2], 3.3, accuracy: 0.001)
        XCTAssertEqual(WHOGrowthData.row(metric: .length, sex: .girl, month: 0)[2], 49.1, accuracy: 0.001)
        XCTAssertEqual(WHOGrowthData.row(metric: .head, sex: .boy, month: 12)[2], 46.1, accuracy: 0.001)

        let boyMedian = GrowthMath.percentile(value: 3.3, metric: .weight, sex: .boy, ageMonths: 0)
        XCTAssertEqual(boyMedian.percentile, 50, accuracy: 0.6)
        XCTAssertEqual(boyMedian.displayPercentile, "50th")

        let girlLength = GrowthMath.percentile(value: 49.1, metric: .length, sex: .girl, ageMonths: 0)
        XCTAssertEqual(girlLength.percentile, 50, accuracy: 0.6)

        let midMonth = GrowthMath.interpolatedRow(metric: .weight, sex: .boy, ageMonths: 0.5)
        XCTAssertGreaterThan(midMonth[2], 3.3)
        XCTAssertLessThan(midMonth[2], 4.5)

        let low = GrowthMath.percentile(value: 2.5, metric: .weight, sex: .boy, ageMonths: 0)
        XCTAssertEqual(low.percentile, 3, accuracy: 0.6)
        XCTAssertEqual(low.bandLabel, "3rd–15th")

        let high = GrowthMath.percentile(value: 4.3, metric: .weight, sex: .boy, ageMonths: 0)
        XCTAssertEqual(high.percentile, 97, accuracy: 0.6)

        let neutral = WHOGrowthData.row(metric: .weight, sex: .neutral, month: 0)
        XCTAssertEqual(neutral[2], (3.3 + 3.2) / 2.0, accuracy: 0.001)

        let curve = GrowthMath.curve(metric: .head, sex: .girl)
        XCTAssertEqual(curve.count, 25)
        XCTAssertEqual(curve.first?.p50 ?? 0, 33.9, accuracy: 0.001)

        let age = GrowthMath.ageMonths(dateOfBirth: "2026-11-26", on: AgeMath.parseDate("2026-12-20"))
        XCTAssertEqual(age, 24 / 30.4375, accuracy: 0.01)
        XCTAssertEqual(GrowthMath.ordinalSuffix(1), "st")
        XCTAssertEqual(GrowthMath.ordinalSuffix(2), "nd")
        XCTAssertEqual(GrowthMath.ordinalSuffix(3), "rd")
        XCTAssertEqual(GrowthMath.ordinalSuffix(11), "th")
    }

    func testActivityDurationAggregation() {
        let family = UUID()
        let baby = UUID()
        let start = Date(timeIntervalSince1970: 1_700_300_000)
        func log(_ type: BabyActivityType, minutes: Int?, ended: Bool, offset: TimeInterval) -> ActivityLog {
            ActivityLog(
                id: UUID(), familyId: family, babyId: baby, loggedBy: nil, activityType: type,
                startedAt: start.addingTimeInterval(offset),
                endedAt: ended ? start.addingTimeInterval(offset + TimeInterval((minutes ?? 0) * 60)) : nil,
                durationMinutes: minutes, notes: "", createdAt: start
            )
        }
        let tummy = log(.tummyTime, minutes: 5, ended: true, offset: 0)
        let bath = log(.bath, minutes: nil, ended: true, offset: 3600)
        let walk = log(.outdoorWalk, minutes: 18, ended: true, offset: 7200)
        let active = log(.skinToSkin, minutes: nil, ended: false, offset: 10_800)
        XCTAssertEqual(ActivityMath.durationMinutes(startedAt: bath.startedAt, endedAt: bath.endedAt, stored: bath.durationMinutes), 0)
        let bathTen = ActivityLog(
            id: UUID(), familyId: family, babyId: baby, loggedBy: nil, activityType: .bath,
            startedAt: start, endedAt: start.addingTimeInterval(10 * 60), durationMinutes: nil, notes: "", createdAt: start
        )
        XCTAssertEqual(bathTen.resolvedDurationMinutes, 10)
        let summary = ActivityMath.summary(logs: [tummy, bathTen, walk, active], now: start.addingTimeInterval(10_800 + 6 * 60))
        XCTAssertEqual(summary.tummyMinutes, 5)
        XCTAssertEqual(summary.tummyCount, 1)
        XCTAssertEqual(summary.totalMinutes, 5 + 10 + 18 + 6)
        XCTAssertEqual(summary.sessionCount, 4)
        XCTAssertEqual(summary.byType[.outdoorWalk], 18)
        XCTAssertEqual(ActivityMath.active([tummy, active])?.id, active.id)
        XCTAssertTrue(ActivityMath.detail(for: tummy).contains("Tummy Time"))
        XCTAssertEqual(ActivityMath.formatMinutes(20), "20m")
        XCTAssertEqual(BabyActivityType.allCases.count, 6)
    }

    func testLocalReminderSchedulingLogic() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let lastFeed = now.addingTimeInterval(-90 * 60)
        XCTAssertEqual(
            ReminderMath.nextFeedFireDate(lastFeedAt: lastFeed, intervalHours: 3, now: now),
            lastFeed.addingTimeInterval(3 * 3600)
        )
        XCTAssertNil(ReminderMath.nextFeedFireDate(lastFeedAt: now.addingTimeInterval(-4 * 3600), intervalHours: 3, now: now))
        XCTAssertNil(ReminderMath.nextFeedFireDate(lastFeedAt: nil, intervalHours: 3, now: now))

        let window = now.addingTimeInterval(40 * 60)
        XCTAssertEqual(
            ReminderMath.napWindowFireDate(windowStart: window, leadMinutes: 10, isSleeping: false, now: now),
            window.addingTimeInterval(-10 * 60)
        )
        XCTAssertNil(ReminderMath.napWindowFireDate(windowStart: window, leadMinutes: 10, isSleeping: true, now: now))
        XCTAssertNil(ReminderMath.napWindowFireDate(windowStart: now.addingTimeInterval(-5 * 60), leadMinutes: 10, isSleeping: false, now: now))

        let comps = ReminderMath.vitaminDComponents(hour: 9, minute: 30)
        XCTAssertEqual(comps.hour, 9)
        XCTAssertEqual(comps.minute, 30)

        var settings = ReminderSettings.default
        settings.vitaminDEnabled = true
        settings.nextFeedEnabled = true
        settings.napWindowEnabled = true
        settings.nextFeedHours = 3
        settings.napLeadMinutes = 10
        let planned = ReminderMath.plannedReminders(
            settings: settings,
            lastFeedAt: lastFeed,
            napWindowStart: window,
            isSleeping: false,
            now: now
        )
        XCTAssertEqual(planned.map(\.identifier), [
            ReminderIdentifier.vitaminD,
            ReminderIdentifier.nextFeed,
            ReminderIdentifier.napWindow,
        ])
        XCTAssertTrue(planned[0].repeatsDaily)
        XCTAssertEqual(planned[1].fireDate, lastFeed.addingTimeInterval(3 * 3600))

        let suite = "ybab.tests.reminders.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        settings.vitaminDHour = 30
        settings.save(defaults: defaults)
        XCTAssertEqual(ReminderSettings.load(defaults: defaults).vitaminDHour, 23)
        defaults.removePersistentDomain(forName: suite)
    }

    func testHealthCatalogsAndTeethingAggregation() {
        XCTAssertEqual(HealthMath.primaryTeeth.count, 20)
        XCTAssertEqual(Set(HealthMath.primaryTeeth.map(\.code)).count, 20)
        XCTAssertEqual(HealthMath.cdcSchedule.filter { $0.milestone == "2 months" }.count, 6)
        XCTAssertTrue(HealthMath.cdcSchedule.contains { $0.name == "DTaP (2-Month)" })
        XCTAssertEqual(HealthMath.tooth(code: "LL-CI")?.name, "Lower left central incisor")

        let family = UUID()
        let baby = UUID()
        let t0 = Date(timeIntervalSince1970: 1_700_400_000)
        let logs = [
            HealthLog(id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: t0, entryType: .teething, name: "Lower left central incisor", dosage: nil, temperatureC: nil, toothCode: "LL-CI", notes: "", createdAt: t0),
            HealthLog(id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: t0.addingTimeInterval(60), entryType: .vaccine, name: "HepB (Birth)", dosage: nil, temperatureC: nil, toothCode: nil, notes: "", createdAt: t0),
            HealthLog(id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: t0.addingTimeInterval(120), entryType: .vitamin, name: HealthMath.vitaminDName, dosage: HealthMath.vitaminDDosage, temperatureC: nil, toothCode: nil, notes: "", createdAt: t0),
            HealthLog(id: UUID(), familyId: family, babyId: baby, loggedBy: nil, loggedAt: t0.addingTimeInterval(180), entryType: .temperature, name: "Temperature", dosage: nil, temperatureC: 38.2, toothCode: nil, notes: "", createdAt: t0),
        ]
        XCTAssertEqual(HealthMath.eruptedTeeth(from: logs)["LL-CI"], t0)
        XCTAssertEqual(HealthMath.completedVaccines(from: logs)["HepB (Birth)"], t0.addingTimeInterval(60))
        XCTAssertEqual(HealthMath.lastVitaminD(from: logs)?.dosage, "400 IU")
        XCTAssertTrue(HealthMath.detail(for: logs[3], unit: .fahrenheit).contains("Fever"))
    }
}
