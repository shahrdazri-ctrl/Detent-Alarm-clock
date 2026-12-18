import Testing
import Foundation
@testable import DETENT

@MainActor @Suite struct DockTests {
    @Test func orbitIsBoundedAndRepeats() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let positions = (0...12).map { NightstandDockViewModel.offset(at: start.addingTimeInterval(Double($0 * 60))) }
        #expect(positions.first == positions.last)
        #expect(positions.allSatisfy { abs($0.width) <= 6 && abs($0.height) <= 6 })
        #expect(positions[0] != positions[1])
    }

    @Test func dragClampsAndPersists() {
        let dock = NightstandDockViewModel()
        let prefs = UserPreferencesModel()
        dock.change(prefs, translation: 1000, height: 400)
        #expect(prefs.nightstandDimLevel == 0.1)
        dock.change(prefs, translation: -1000, height: 400)
        #expect(prefs.nightstandDimLevel == 1)
    }
}
