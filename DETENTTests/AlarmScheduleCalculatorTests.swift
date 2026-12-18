import Foundation
import Testing
@testable import DETENT

typealias MathEngine = AlarmScheduleCalculator

let ny: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    return calendar
}()

func instant(_ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0, _ second: Int = 0) -> Date {
    ny.date(from: DateComponents(year: 2027, month: month, day: day, hour: hour, minute: minute, second: second))!
}

@Suite struct AlarmScheduleCalculatorTests {
    func next(_ now: Date, _ hour: Int, _ minute: Int, _ days: WeekdayMask = []) -> Date? {
        MathEngine.nextFireDate(hour: hour, minute: minute, weekdayMask: days, after: now, calendar: ny)
    }

    @Test func testOneShotLaterToday() {
        #expect(next(instant(1, 1, 6), 7, 30) == instant(1, 1, 7, 30))
    }
    @Test func testOneShotPastTodayRollsToTomorrow() {
        #expect(next(instant(1, 1, 7, 30, 1), 7, 30) == instant(1, 2, 7, 30))
    }
    @Test func testOneShotExactSecondMatchRollsToTomorrow() {
        #expect(next(instant(1, 1, 7, 30), 7, 30) == instant(1, 2, 7, 30))
    }
    @Test func testRepeatingWeekdaysFridayAfterFireJumpsToMonday() {
        #expect(next(instant(1, 1, 8), 7, 0, .weekdays) == instant(1, 4, 7))
    }
    @Test func testRepeatingSingleWeekdaySameDayBeforeFire() {
        #expect(next(instant(1, 6, 6, 15), 6, 30, .wednesday) == instant(1, 6, 6, 30))
    }
    @Test func testRepeatingSingleWeekdaySameDayAfterFireJumps7Days() {
        #expect(next(instant(1, 6, 6, 31), 6, 30, .wednesday) == instant(1, 13, 6, 30))
    }
    @Test func testDSTSpringForwardNonExistentHour() {
        for days in [WeekdayMask.none, .sunday] {
            #expect(next(instant(3, 13, 23), 2, 30, days) == instant(3, 14, 3, 30))
        }
    }
    @Test func testDSTFallBackRepeatedHourTakesFirstOccurrence() {
        let first = instant(11, 7).addingTimeInterval(5400)
        #expect(next(instant(11, 6, 23), 1, 30, .sunday) == first)
        #expect(ny.timeZone.secondsFromGMT(for: first) == -14400)
    }
    @Test func testCountdownStringFormattingEdgeCases() {
        let start = instant(1, 1)
        for (seconds, label) in [(59, "<1M"), (2520, "42M"), (27700, "7H 42M"), (86340, "23H 59M")] {
            let end = start.addingTimeInterval(Double(seconds))
            #expect(MathEngine.countdownString(until: end, from: start) == "RINGING IN " + label)
        }
    }
    @Test func testWeekdayMaskSummaryLabels() {
        let custom: WeekdayMask = [.monday, .wednesday, .friday]
        #expect(custom.summaryLabel == "MON WED FRI")
        #expect(WeekdayMask.everyDay.summaryLabel == "EVERY DAY")
        #expect(WeekdayMask.none.summaryLabel == "ONCE")
        #expect(WeekdayMask.weekends.summaryLabel == "WEEKENDS")
        #expect(WeekdayMask.weekdays.summaryLabel == "WEEKDAYS")
    }
    @Test func testDeterministicAlarmUUIDRoundTrip() {
        let id = AlarmUUIDFactory.makePrimaryUUID(slotNumber: 1)
        let backup = AlarmUUIDFactory.makeWakeCheckUUID(forPrimaryID: id)
        #expect(id.uuidString.hasPrefix("4445544E"))
        #expect(backup.uuidString.hasPrefix("44455457"))
        #expect(id.uuidString.suffix(12) == backup.uuidString.suffix(12))
        #expect(!AlarmUUIDFactory.isWakeCheckUUID(id))
        #expect(AlarmUUIDFactory.isWakeCheckUUID(backup))
    }
    @Test func testMidnightWrapAroundWheelMinutes() {
        let last = (1440 - 5) % 1440
        #expect(last == 23 * 60 + 55)
        #expect((last + 5) % 1440 == 0)
    }
}
