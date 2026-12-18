import Foundation
import SwiftUI
import AlarmKit
import ActivityKit
import AppIntents

actor AlarmKitManager: AlarmSchedulingProtocol {
    static let shared = AlarmKitManager()
    private var busy = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    // Actor calls can reenter during the OS schedule await. Keep individual mutations ordered.
    private func acquire() async {
        if busy { await withCheckedContinuation { waiting.append($0) } }
        else { busy = true }
    }
    private func release() {
        if waiting.isEmpty { busy = false } else { waiting.removeFirst().resume() }
    }

    func authorizationStatus() -> AlarmAuthStatus {
        switch AlarmManager.shared.authorizationState {
        case .authorized: return .authorized
        case .denied: return .denied
        default: return .notDetermined
        }
    }

    func requestAuthorization() async throws -> AlarmAuthStatus {
        if authorizationStatus() == .notDetermined { _ = try await AlarmManager.shared.requestAuthorization() }
        return authorizationStatus()
    }

    func activeSystemAlarms() throws -> [SystemAlarmRecord] {
        try AlarmManager.shared.alarms.map { alarm in
            let state: ScheduledAlarmLifecycleState
            switch alarm.state {
            case .alerting: state = .alerting
            case .countdown: state = .countdown
            case .paused: state = .paused
            default: state = .scheduled
            }
            return SystemAlarmRecord(id: alarm.id, state: state)
        }
    }

    func schedulePrimaryAlarm(_ descriptor: AlarmDescriptor, theme: HardwareTheme) async throws {
        let names: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        let days = descriptor.weekdayMask.calendarWeekdays.map { names[$0 - 1] }
        let time = Alarm.Schedule.Relative.Time(hour: descriptor.hour, minute: descriptor.minute)
        let schedule = Alarm.Schedule.relative(.init(time: time, repeats: days.isEmpty ? .never : .weekly(days)))
        try await install(descriptor, id: descriptor.id, schedule: schedule, theme: theme, backup: false)
    }

    func scheduleTestRing(inSeconds seconds: TimeInterval, descriptor: AlarmDescriptor, theme: HardwareTheme) async throws {
        try await install(descriptor, id: AlarmSync.testID, schedule: .fixed(Date().addingTimeInterval(seconds)),
                          theme: theme, backup: false)
    }

    func scheduleWakeCheckBackup(forPrimaryID primaryID: UUID, fireDate: Date, tone: AlarmTone,
                                 theme: HardwareTheme) async throws {
        let id = AlarmUUIDFactory.makeWakeCheckUUID(forPrimaryID: primaryID)
        let slot = Int(primaryID.uuidString.suffix(12).prefix(4), radix: 16) ?? 1
        let time = Calendar.current.dateComponents([.hour, .minute], from: fireDate)
        let descriptor = AlarmDescriptor(id: id, slotNumber: slot, label: "WAKE CHECK", hour: time.hour ?? 0,
            minute: time.minute ?? 0, weekdayMask: [], isEnabled: true, tone: tone, disarmType: .safeCracker,
            difficulty: .light, snoozeMode: .off, wakeCheckEnabled: false)
        try await install(descriptor, id: id, schedule: .fixed(fireDate), theme: theme, backup: true)
    }

    private func install(_ a: AlarmDescriptor, id: UUID, schedule: Alarm.Schedule,
                         theme: HardwareTheme, backup: Bool) async throws {
        await acquire()
        defer { release() }
        guard authorizationStatus() == .authorized else { throw DetentAlarmError.permissionDenied }
        guard try !activeSystemAlarms().contains(where: { $0.id == id && $0.state == .alerting })
            else { throw DetentAlarmError.alerting }
        let snooze = a.snoozeMode.durationSeconds
        let button = AlarmButton(text: snooze == nil ? "DISARM" : "SNOOZE",
            textColor: theme == .matteGraphite ? .black : .white,
            systemImageName: snooze == nil ? "dial.high.fill" : "zzz")
        let alert = AlarmPresentation.Alert(title: "\(a.label)", secondaryButton: button,
            secondaryButtonBehavior: snooze == nil ? .custom : .countdown)
        let countdown: AlarmPresentation.Countdown? = snooze == nil ? nil : .init(title: "SNOOZE")
        let metadata = DetentAlarmMetadata(alarmID: id, slotNumber: a.slotNumber, label: a.label,
            disarmTypeRaw: a.disarmType.rawValue, difficultyRaw: a.difficulty.rawValue, toneRaw: a.tone.rawValue,
            themeRaw: theme.rawValue, isWakeCheckBackup: backup, scheduledHour: a.hour, scheduledMinute: a.minute)
        let attributes = AlarmAttributes(presentation: AlarmPresentation(alert: alert, countdown: countdown, paused: nil),
            metadata: metadata, tintColor: HardwareThemePalette.palette(for: theme).hardwareAccent)
        let exists = Bundle.main.url(forResource: a.tone.rawValue, withExtension: "caf") != nil
        let config = AlarmManager.AlarmConfiguration<DetentAlarmMetadata>(
            countdownDuration: snooze.map { Alarm.CountdownDuration(preAlert: nil, postAlert: $0) },
            schedule: schedule, attributes: attributes,
            stopIntent: AlarmStopIntent(alarmIDString: id.uuidString, toneRaw: a.tone.rawValue),
            secondaryIntent: snooze == nil ? OpenDisarmIntent(alarmIDString: id.uuidString, toneRaw: a.tone.rawValue) : nil,
            sound: exists ? .named(a.tone.bundleFilename) : .default)
        _ = try await AlarmManager.shared.schedule(id: id, configuration: config)
    }

    func stopAlarm(id: UUID) async throws {
        await acquire()
        defer { release() }
        if try activeSystemAlarms().contains(where: { $0.id == id && $0.state == .alerting }) {
            try AlarmManager.shared.stop(id: id)
        }
    }

    func cancelAlarm(id: UUID) async throws {
        await acquire()
        defer { release() }
        guard let record = try activeSystemAlarms().first(where: { $0.id == id }) else { return }
        guard record.state != .alerting else { throw DetentAlarmError.alerting }
        try AlarmManager.shared.cancel(id: id)
    }

    func syncAlarms(_ descriptors: [AlarmDescriptor], previousSignatures: [UUID: String],
                    theme: HardwareTheme) async throws -> [UUID: String] {
        try await AlarmSync.reconcile(self, descriptors, previousSignatures, theme)
    }
}
