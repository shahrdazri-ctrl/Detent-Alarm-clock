import Foundation

struct SharedAlarmSnapshot: Codable, Sendable, Equatable {
    var recentDays: [DotMatrixCellState]? = nil
    var descriptor: AlarmDescriptor?
    var nextAlarmID: UUID?
    var nextAlarmSlotNumber = 1
    var nextAlarmHour = 7
    var nextAlarmMinute = 0
    var nextAlarmLabel = "WAKE"
    var nextAlarmFireDate: Date?
    var nextAlarmIsArmed = false
    var nextAlarmDisarmTag = DisarmType.safeCracker.shortTag
    var nextAlarmRepeatSummary = WeekdayMask.weekdays.summaryLabel
    var currentFirstRingStreak = 0
    var activeThemeRaw = HardwareTheme.dieterChalk.rawValue
    var use24HourClock = false
    var updatedAt = Date.distantPast
}

struct PendingDisarmPayload: Codable, Sendable, Equatable {
    let alarmID: UUID
    var tone: AlarmTone? = nil
    let requiresAudioHandover: Bool
    let firedAt: Date
}

struct PendingWakeCheck: Codable, Sendable, Equatable {
    let alarmID: UUID
    let deadline: Date
}
