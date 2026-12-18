import Foundation
import AlarmKit

/// Lightweight, Sendable, Codable metadata attached to every DETENT AlarmKit alarm.
/// Compiled into both Main App and DetentWidgetExtension from Shared/.
public struct DetentAlarmMetadata: AlarmMetadata, Codable, Hashable, Sendable {
    public let alarmID: UUID
    public let slotNumber: Int
    public let label: String
    public let disarmTypeRaw: String
    public let difficultyRaw: String
    public let toneRaw: String
    public let themeRaw: String
    public let isWakeCheckBackup: Bool
    public let scheduledHour: Int
    public let scheduledMinute: Int

    public init(
        alarmID: UUID,
        slotNumber: Int,
        label: String,
        disarmTypeRaw: String,
        difficultyRaw: String,
        toneRaw: String,
        themeRaw: String,
        isWakeCheckBackup: Bool,
        scheduledHour: Int,
        scheduledMinute: Int
    ) {
        self.alarmID = alarmID
        self.slotNumber = slotNumber
        self.label = label
        self.disarmTypeRaw = disarmTypeRaw
        self.difficultyRaw = difficultyRaw
        self.toneRaw = toneRaw
        self.themeRaw = themeRaw
        self.isWakeCheckBackup = isWakeCheckBackup
        self.scheduledHour = scheduledHour
        self.scheduledMinute = scheduledMinute
    }

    public var disarmType: DisarmType {
        DisarmType(rawValue: disarmTypeRaw) ?? .safeCracker
    }

    public var difficulty: DisarmDifficulty {
        DisarmDifficulty(rawValue: difficultyRaw) ?? .standard
    }

    public var theme: HardwareTheme {
        HardwareTheme(rawValue: themeRaw) ?? .dieterChalk
    }

    public var tone: AlarmTone {
        AlarmTone(rawValue: toneRaw) ?? .dieterPulse
    }

    public var formatted24hTime: String {
        String(format: "%02d:%02d", scheduledHour, scheduledMinute)
    }
}
