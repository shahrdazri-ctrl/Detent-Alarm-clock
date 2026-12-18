import Foundation
import SwiftData

@Model
final class WakeLogEntry {
    var id: UUID = UUID()
    var alarmID: UUID = UUID()
    var alarmLabel: String = "WAKE"
    var localDayKey: String = ""
    var scheduledFireDate: Date = Date()
    var disarmedAt: Date = Date()
    var disarmDurationSeconds: Double = 0.0
    var disarmTypeRaw: String = DisarmType.safeCracker.rawValue
    var difficultyRaw: String = DisarmDifficulty.standard.rawValue
    var snoozeCount: Int = 0
    var usedEmergencyOverride: Bool = false
    var passedWakeCheck: Bool = true

    init() {}

    var isCleanFirstRing: Bool { snoozeCount == 0 && !usedEmergencyOverride && passedWakeCheck }

    func snapshot() -> WakeLogSnapshot {
        WakeLogSnapshot(localDayKey: localDayKey, disarmDurationSeconds: disarmDurationSeconds,
            snoozeCount: snoozeCount, usedEmergencyOverride: usedEmergencyOverride, passedWakeCheck: passedWakeCheck)
    }
}
