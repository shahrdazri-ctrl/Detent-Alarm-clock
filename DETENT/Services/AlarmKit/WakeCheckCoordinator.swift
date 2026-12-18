import Foundation
import UserNotifications
import OSLog

struct WakeCheckCoordinator: Sendable {
    let scheduler: any AlarmSchedulingProtocol
    let store: AppGroupStore
    let notifications: Bool

    func begin(_ alarm: AlarmDescriptor, theme: HardwareTheme, now: Date) async throws {
        let deadline = now.addingTimeInterval(AppConstants.wakeCheckDelaySeconds + AppConstants.wakeCheckConfirmWindowSeconds)
        try await scheduler.scheduleWakeCheckBackup(forPrimaryID: alarm.id, fireDate: deadline, tone: alarm.tone, theme: theme)
        store.recordPendingWakeCheck(alarmID: alarm.id, deadline: deadline)
        guard notifications else { return }
        let center = UNUserNotificationCenter.current()
        do {
            guard try await center.requestAuthorization(options: [.alert, .sound]) else { return }
            let content = UNMutableNotificationContent()
            content.title = "DETENT Wake Check"
            content.body = "Tap within 90s to confirm you’re awake, or backup alarm rings!"
            content.sound = .default
            content.userInfo = ["url": "detent://wakecheck/" + alarm.id.uuidString]
            let delay = max(1, deadline.timeIntervalSinceNow - AppConstants.wakeCheckConfirmWindowSeconds)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
            try await center.add(UNNotificationRequest(identifier: alarm.id.uuidString, content: content, trigger: trigger))
        } catch {
            Logger(subsystem: AppConstants.mainBundleID, category: "WakeCheck").notice("Nudge unavailable \(error.localizedDescription)")
        }
    }

    func confirm(_ check: PendingWakeCheck, now: Date) async throws {
        guard store.pendingWakeCheck() == check, now < check.deadline,
              check.deadline.timeIntervalSince(now) <= AppConstants.wakeCheckConfirmWindowSeconds
            else { throw DetentAlarmError.expired }
        try await scheduler.cancelAlarm(id: AlarmUUIDFactory.makeWakeCheckUUID(forPrimaryID: check.alarmID))
        if notifications {
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [check.alarmID.uuidString])
            center.removeDeliveredNotifications(withIdentifiers: [check.alarmID.uuidString])
        }
        store.clearPendingWakeCheck()
    }
}
