import Testing
import Foundation
@testable import DETENT

@Suite struct ConsoleTests {
    @Test func checkSafeAreaFit() {
        for size in [CGSize(width: 375, height: 647), CGSize(width: 402, height: 778)] {
            let m = ConsoleMetrics(size)
            let stack = 348 + m.diameter + 14 + 6 * m.gap + 2 * m.padding
            #expect(stack <= size.height + 0.01)
            #expect(m.diameter >= 208)
            #expect(m.diameter + 14 + 18 + 64 + m.inset * 2 <= size.width)
        }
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
