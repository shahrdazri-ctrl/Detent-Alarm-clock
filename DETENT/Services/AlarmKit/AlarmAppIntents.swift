import Foundation
import AppIntents
import WidgetKit

extension Notification.Name {
    static let detentDisarm = Notification.Name("detent.disarm")
    static let detentToggle = Notification.Name("detent.toggle")
}

struct OpenDisarmIntent: LiveActivityIntent {
    static var title: LocalizedStringResource { "Disarm DETENT Alarm" }
    static var openAppWhenRun: Bool { true }
    @Parameter(title: "Alarm ID") var alarmIDString: String
    @Parameter(title: "Tone") var toneRaw: String
    init() {}
    init(alarmIDString: String, toneRaw: String) {
        self.alarmIDString = alarmIDString
        self.toneRaw = toneRaw
    }
    func record(in store: AppGroupStore) {
        guard let id = UUID(uuidString: alarmIDString) else { return }
        store.recordPendingDisarm(alarmID: id, requiresAudioHandover: false, firedAt: .now,
                                  tone: AlarmTone(rawValue: toneRaw))
    }
    func perform() async throws -> some IntentResult {
        record(in: .shared)
        NotificationCenter.default.post(name: .detentDisarm, object: nil)
        return .result()
    }
}

struct AlarmStopIntent: LiveActivityIntent {
    static var title: LocalizedStringResource { "Open Mechanical Disarm" }
    static var openAppWhenRun: Bool { true }
    @Parameter(title: "Alarm ID") var alarmIDString: String
    @Parameter(title: "Tone") var toneRaw: String
    init() {}
    init(alarmIDString: String, toneRaw: String) {
        self.alarmIDString = alarmIDString
        self.toneRaw = toneRaw
    }
    func record(in store: AppGroupStore) {
        guard let id = UUID(uuidString: alarmIDString) else { return }
        store.recordPendingDisarm(alarmID: id, requiresAudioHandover: true, firedAt: .now,
                                  tone: AlarmTone(rawValue: toneRaw))
    }
    func perform() async throws -> some IntentResult {
        record(in: .shared)
        NotificationCenter.default.post(name: .detentDisarm, object: nil)
        return .result()
    }
}

struct ToggleNextAlarmControlIntent: SetValueIntent {
    static var title: LocalizedStringResource { "Toggle Tonight’s DETENT Alarm" }
    @Parameter(title: "Armed") var value: Bool

    func perform() async throws -> some IntentResult {
        var snapshot = AppGroupStore.shared.loadSnapshot()
        guard var alarm = snapshot.descriptor else { throw DetentAlarmError.missingSlot }
        let manager = AlarmKitManager.shared
        guard await manager.authorizationStatus() == .authorized else { throw DetentAlarmError.permissionDenied }
        alarm.isEnabled = value
        if value {
            try await manager.schedulePrimaryAlarm(alarm, theme: HardwareTheme(rawValue: snapshot.activeThemeRaw) ?? .dieterChalk)
        } else { try await manager.cancelAlarm(id: alarm.id) }
        snapshot.nextAlarmIsArmed = value
        snapshot.descriptor = alarm
        snapshot.nextAlarmFireDate = value ? AlarmScheduleCalculator.nextFireDate(hour: alarm.hour,
            minute: alarm.minute, weekdayMask: alarm.weekdayMask, after: .now, calendar: .current) : nil
        snapshot.updatedAt = .now
        AppGroupStore.shared.saveSnapshot(snapshot)
        NotificationCenter.default.post(name: .detentToggle, object: nil)
        WidgetCenter.shared.reloadAllTimelines()
        ControlCenter.shared.reloadAllControls()
        return .result()
    }
}
