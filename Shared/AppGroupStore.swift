import Foundation
import WidgetKit

struct AppGroupStore: Sendable {
    private typealias Key = AppConstants.SharedKey
    static let shared = AppGroupStore()
    var suiteName = AppConstants.appGroupID
    private var defaults: UserDefaults { UserDefaults(suiteName: suiteName) ?? .standard }

    // One encoded value per event prevents mixed fields from concurrent processes.
    private func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }

    private func read<T: Decodable>(_ key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    func saveSnapshot(_ snapshot: SharedAlarmSnapshot) {
        save(snapshot, key: Key.snapshotJSON)
        #if !WIDGET_EXTENSION
        WidgetCenter.shared.reloadAllTimelines()
        ControlCenter.shared.reloadAllControls()
        #endif
    }

    func loadSnapshot() -> SharedAlarmSnapshot { read(Key.snapshotJSON) ?? SharedAlarmSnapshot() }

    func recordPendingDisarm(alarmID: UUID, requiresAudioHandover: Bool, firedAt: Date, tone: AlarmTone? = nil) {
        save(PendingDisarmPayload(alarmID: alarmID, tone: tone, requiresAudioHandover: requiresAudioHandover,
                                  firedAt: firedAt), key: Key.pendingDisarmAlarmID)
    }

    func consumePendingDisarm() -> PendingDisarmPayload? { read(Key.pendingDisarmAlarmID) }

    func clearPendingDisarm(afterSolving payload: PendingDisarmPayload) {
        if consumePendingDisarm() == payload { defaults.removeObject(forKey: Key.pendingDisarmAlarmID) }
    }

    func recordPendingWakeCheck(alarmID: UUID, deadline: Date) {
        save(PendingWakeCheck(alarmID: alarmID, deadline: deadline), key: Key.pendingWakeCheckAlarmID)
    }

    func pendingWakeCheck() -> PendingWakeCheck? { read(Key.pendingWakeCheckAlarmID) }
    func clearPendingWakeCheck() { defaults.removeObject(forKey: Key.pendingWakeCheckAlarmID) }
}

extension AppGroupStore {
    func loadCachedProEntitlement() -> Bool { defaults.bool(forKey: Key.cachedProEntitlement) }
    func saveCachedProEntitlement(_ active: Bool) {
        defaults.set(active, forKey: Key.cachedProEntitlement)
        defaults.set(Date(), forKey: Key.cachedEntitlementTimestamp)
    }
}
