import XCTest
@testable import HabitBotanyCore

final class GrowthTests: XCTestCase {
    let start = Day(year: 2026, month: 1, day: 5) // Monday
    func habit(_ count: Int, variety: Variety = .classic) -> Habit {
        Habit(name: "Read", species: .bamboo, variety: variety, created: start,
              completions: Set((0..<count).map { start.adding($0) }))
    }
    func testCivilDayUsesLocalCalendarAndSurvivesDST() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let before = calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 0))!
        let after = calendar.date(from: DateComponents(year: 2026, month: 3, day: 9, hour: 0))!
        XCTAssertEqual(after.timeIntervalSince(before), 23 * 3600)
        XCTAssertEqual(Day(before, calendar: calendar).adding(1), Day(after, calendar: calendar))
    }
    func testWeekdaysAndMonthBoundaries() {
        XCTAssertEqual(start.weekday, 1)
        XCTAssertEqual(start.adding(6).weekday, 7)
        XCTAssertEqual(Day(year: 2026, month: 2, day: 1).adding(-1).monthKey, 202601)
        XCTAssertEqual(Day(year: 2024, month: 2, day: 28).adding(1).dayOfMonth, 29)
    }
    func testTodayIsNotAnOverdueDay() {
        let result = GrowthEngine.calculate(habit(0), today: start)
        XCTAssertEqual(result.missed, 0); XCTAssertEqual(result.wilt, 0)
    }
    func testTwoConsecutiveCompletionsSprout() {
        XCTAssertEqual(GrowthEngine.calculate(habit(1), today: start).stage, 0)
        XCTAssertEqual(GrowthEngine.calculate(habit(2), today: start.adding(1)).stage, 1)
    }
    func testDuplicateWateringIsIdempotent() {
        var h = habit(1); h.completions.insert(start)
        XCTAssertEqual(GrowthEngine.calculate(h, today: start).total, 1)
        XCTAssertFalse(h.canWater(on: start))
    }
    func testWindowThresholdsAndSevenDayBonusCannotSkipCompletions() {
        XCTAssertEqual(GrowthEngine.calculate(habit(6), today: start.adding(5)).stage, 1)
        XCTAssertEqual(GrowthEngine.calculate(habit(7), today: start.adding(6)).stage, 2)
        XCTAssertEqual(GrowthEngine.calculate(habit(16), today: start.adding(15)).stage, 2)
        XCTAssertEqual(GrowthEngine.calculate(habit(17), today: start.adding(16)).stage, 3)
    }
    func testExplicitThresholdsReachBloomAt77Completions() {
        XCTAssertEqual(GrowthEngine.calculate(habit(76), today: start.adding(75)).stage, 5)
        XCTAssertEqual(GrowthEngine.calculate(habit(77), today: start.adding(76)).stage, 6)
    }
    func testLegendaryRequires90UninterruptedCalendarDays() {
        XCTAssertEqual(GrowthEngine.calculate(habit(89), today: start.adding(88)).stage, 6)
        XCTAssertEqual(GrowthEngine.calculate(habit(90), today: start.adding(89)).stage, 7)
    }
    func testCorpseFlowerRequires180Days() {
        XCTAssertEqual(GrowthEngine.calculate(habit(90, variety: .corpseFlower), today: start.adding(89)).stage, 6)
        XCTAssertEqual(GrowthEngine.calculate(habit(180, variety: .corpseFlower), today: start.adding(179)).stage, 7)
    }
    func testLongAbsenceCanOnlyLoseOneAttainedStage() {
        let result = GrowthEngine.calculate(habit(77), today: start.adding(200))
        XCTAssertEqual(result.highestStage, 6); XCTAssertEqual(result.stage, 5)
        XCTAssertEqual(result.progress, 0); XCTAssertEqual(result.wilt, 1)
    }
    func testReturnWithin48HoursRestoresPlant() {
        var h = habit(7)
        XCTAssertEqual(GrowthEngine.calculate(h, today: start.adding(8)).stage, 1)
        h.completions.insert(start.adding(8))
        let result = GrowthEngine.calculate(h, today: start.adding(8))
        XCTAssertEqual(result.stage, 2); XCTAssertEqual(result.wilt, 0)
        XCTAssertEqual(result.streak, 1)
    }
    func testRestDaysDoNotBreakScheduledStreak() {
        var h = habit(5); h.initialDays = Set(1...5)
        XCTAssertEqual(GrowthEngine.calculate(h, today: start.adding(7)).streak, 5)
        XCTAssertFalse(h.canWater(on: start.adding(5)))
        h.completions.insert(start.adding(7))
        XCTAssertEqual(GrowthEngine.calculate(h, today: start.adding(7)).streak, 6)
    }
    func testOffScheduleCompletionDoesNotEarnGrowth() {
        var h = habit(7); h.initialDays = Set(1...5)
        XCTAssertEqual(GrowthEngine.calculate(h, today: start.adding(6)).total, 5)
    }
    func testScheduleEditsStartTomorrowAndPreserveHistory() {
        var h = habit(5)
        h.changeSchedule([2, 4], today: start.adding(4))
        XCTAssertTrue(h.scheduled(start)); XCTAssertTrue(h.scheduled(start.adding(4)))
        XCTAssertFalse(h.scheduled(start.adding(7)))
        XCTAssertTrue(h.scheduled(start.adding(8)))
        XCTAssertEqual(GrowthEngine.calculate(h, today: start.adding(4)).total, 5)
    }
    func testRepeatedScheduleEditReplacesTomorrowOnly() {
        var h = habit(2)
        h.changeSchedule([2], today: start)
        h.changeSchedule([3], today: start)
        XCTAssertEqual(h.changes.count, 1)
        XCTAssertEqual(h.days(on: start), Set(1...7))
        XCTAssertEqual(h.days(on: start.adding(1)), [3])
    }
    func testGraceProtectsStreakButEarnsNoPointsOrLegendaryCredit() {
        var h = habit(91); h.completions.remove(start.adding(44)); h.graceDays.insert(start.adding(44))
        let result = GrowthEngine.calculate(h, today: start.adding(90))
        XCTAssertEqual(result.streak, 91); XCTAssertEqual(result.total, 90)
        XCTAssertEqual(result.stage, 6)
    }
    func testGraceIsLimitedAcrossAllHabitsPerCalendarMonth() {
        var h = habit(7)
        let today = start.adding(8)
        XCTAssertTrue(GrowthEngine.canUseGrace(habit: h, allHabits: [h], today: today))
        var other = habit(0); other.graceDays.insert(start.adding(2))
        XCTAssertFalse(GrowthEngine.canUseGrace(habit: h, allHabits: [h, other], today: today))
        h.completions.insert(today.adding(-1))
        XCTAssertFalse(GrowthEngine.canUseGrace(habit: h, allHabits: [h], today: today))
    }
    func testGraceCannotReachIntoPreviousMonth() {
        let h = habit(0)
        XCTAssertFalse(GrowthEngine.canUseGrace(habit: h, allHabits: [h], today: Day(year: 2026, month: 2, day: 1)))
    }
    func testArchiveFreezesGrowthAndPreventsWatering() {
        var h = habit(17); h.archived = start.adding(16)
        XCTAssertEqual(GrowthEngine.calculate(h, today: start.adding(30)), GrowthEngine.calculate(h, today: start.adding(200)))
        XCTAssertEqual(GrowthEngine.calculate(h).wilt, 1)
        XCTAssertFalse(h.canWater(on: start.adding(17)))
    }
    func testFutureCompletionsDoNotCount() {
        XCTAssertEqual(GrowthEngine.calculate(habit(180), today: start).total, 1)
    }
    func testUnfinishedArchiveDayDoesNotBecomeAMissTomorrow() {
        var h = habit(7); h.archived = start.adding(7)
        XCTAssertEqual(GrowthEngine.calculate(h, today: start.adding(7)), GrowthEngine.calculate(h, today: start.adding(30)))
    }
    func testPersistenceRoundTripPreservesDatesAndSchedules() throws {
        var h = habit(17); h.changeSchedule([1, 3, 5], today: start.adding(10))
        h.graceDays = [start.adding(20)]
        let encoded = try JSONEncoder().encode(h)
        XCTAssertEqual(try JSONDecoder().decode(Habit.self, from: encoded), h)
    }
    func testSampleGardenIsSeparateAndHasFiveSpecies() {
        let samples = sampleGarden(today: start.adding(100))
        XCTAssertEqual(samples.count, 5)
        XCTAssertEqual(Set(samples.map(\.species)).count, 5)
        XCTAssertTrue(samples.allSatisfy { !$0.completions.contains(start.adding(100)) })
    }
}
