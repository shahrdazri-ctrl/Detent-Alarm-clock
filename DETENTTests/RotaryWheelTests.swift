import Foundation
import Testing
@testable import DETENT

@Suite struct RotaryWheelTests {
    @Test(arguments: [true, false])
    func revolution(fine: Bool) {
        var tracker = RotaryWheelTracker()
        var total = 0
        for degree in 0...361 {
            let angle = Double(degree) * Double.pi / 180
            let point = CGPoint(x: 100 * cos(angle), y: 100 * sin(angle))
            total += tracker.updateDrag(point: point, center: .zero, isFineMode: fine).minuteStepsDelta
        }
        #expect(total == (fine ? 60 : 24))
    }

    @Test func seamAndWrap() {
        var tracker = RotaryWheelTracker()
        _ = tracker.updateDrag(point: CGPoint(x: -100, y: 8), center: .zero, isFineMode: true)
        let result = tracker.updateDrag(point: CGPoint(x: -100, y: -8), center: .zero, isFineMode: true)
        #expect(result.minuteStepsDelta == 1)
        let previous = RotaryWheelTracker.applyMinuteDelta(hour: 0, minute: 0, deltaMinutes: -5)
        #expect(previous.hour == 23)
        #expect(previous.minute == 55)
    }
}
