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
}
