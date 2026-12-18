import Foundation
import SwiftData

@Model
final class AlarmModel {
    var id: UUID = UUID()
    var slotNumber: Int = 1
    var label: String = "WAKE"
    var hour: Int = 7
    var minute: Int = 0
    var weekdayMaskRaw: Int = WeekdayMask.weekdays.rawValue
    var isEnabled: Bool = false
    var toneRaw: String = AlarmTone.dieterPulse.rawValue
    var disarmTypeRaw: String = DisarmType.safeCracker.rawValue
    var difficultyRaw: String = DisarmDifficulty.standard.rawValue
    var snoozeModeRaw: String = SnoozeMode.off.rawValue
    var wakeCheckEnabled: Bool = false
    var lastScheduledSignature: String = ""
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(slotNumber: Int = 1) {
        self.slotNumber = slotNumber
        id = AlarmUUIDFactory.makePrimaryUUID(slotNumber: slotNumber)
    }

    func toDescriptor() -> AlarmDescriptor {
        AlarmDescriptor(id: id, slotNumber: slotNumber, label: String(label.prefix(18)),
            hour: min(23, max(0, hour)), minute: min(59, max(0, minute)),
            weekdayMask: WeekdayMask(rawValue: weekdayMaskRaw & 127), isEnabled: isEnabled,
            tone: AlarmTone(rawValue: toneRaw) ?? .dieterPulse,
            disarmType: DisarmType(rawValue: disarmTypeRaw) ?? .safeCracker,
            difficulty: DisarmDifficulty(rawValue: difficultyRaw) ?? .standard,
            snoozeMode: SnoozeMode(rawValue: snoozeModeRaw) ?? .off,
            wakeCheckEnabled: wakeCheckEnabled)
    }
}
