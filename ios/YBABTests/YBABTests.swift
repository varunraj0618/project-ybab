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
