import Testing
import Foundation
@testable import DETENT

@Suite struct ConsoleTests {
    @Test func checkSafeAreaFit() {
        for size in [CGSize(width: 375, height: 647), CGSize(width: 402, height: 778)] {
            let m = ConsoleMetrics(size)
            let stack = 244 + m.screen + m.diameter + 5 * m.gap + 2 * m.padding
            #expect(stack <= size.height + 0.01)
            #expect(m.diameter >= 208)
            #expect(m.diameter + 14 + 18 + 64 + m.inset * 2 <= size.width)
        }
    }

    @Test func bannerReservesItsOwnRow() {
        for size in [CGSize(width: 375, height: 647), CGSize(width: 402, height: 778)] {
            let m = ConsoleMetrics(size, banner: true)
            #expect(m.height - 54 <= size.height + 0.01)
            if size.height >= 700 { #expect(m.height <= size.height + 0.01) }
            #expect(m.gap >= 10)
            #expect(m.screen >= 136)
        }
    }

    @Test func readoutRespectsClockPreference() {
        #expect(AlarmReadout.time(hour: 0, minute: 5, use24HourClock: false) == "12:05 AM")
        #expect(AlarmReadout.time(hour: 12, minute: 0, use24HourClock: false) == "12:00 PM")
        #expect(AlarmReadout.time(hour: 23, minute: 15, use24HourClock: false) == "11:15 PM")
        #expect(AlarmReadout.time(hour: 0, minute: 5, use24HourClock: true) == "00:05")
    }

    @Test @MainActor func slotsAndClock() throws {
        let model = try ConsoleViewModel(AppDependencies(arguments: ["-UITEST_MODE"]))
        model.services.tactile.isEnabled = false
        model.active.minute = 0
        model.active.hour = 0
        model.step(-5, 0.1)
        #expect(model.active.hour == 23)
        #expect(model.active.minute == 55)
        model.addSlot()
        #expect(model.router.upgrade == .multipleAlarms)
        #expect(model.slots.count == 1)
        model.isPro = true
        model.addSlot()
        #expect(model.active.hour == 8)
        model.removeSlot(model.active)
        #expect(model.active.hour == 23)
        model.removeSlot(model.active)
        #expect(model.slots.count == 1)
    }
}
