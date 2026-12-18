import Foundation

public enum AlarmAuthStatus: String, Sendable, Equatable {
    case notDetermined
    case authorized
    case denied
}

public enum ScheduledAlarmLifecycleState: String, Sendable, Equatable {
    case scheduled
    case countdown
    case paused
    case alerting
}

public struct SystemAlarmRecord: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let state: ScheduledAlarmLifecycleState
}

public protocol AlarmSchedulingProtocol: Sendable {
    func authorizationStatus() async -> AlarmAuthStatus
    func requestAuthorization() async throws -> AlarmAuthStatus
    func activeSystemAlarms() async throws -> [SystemAlarmRecord]
    func schedulePrimaryAlarm(_ descriptor: AlarmDescriptor, theme: HardwareTheme) async throws
    func scheduleWakeCheckBackup(forPrimaryID primaryID: UUID, fireDate: Date, tone: AlarmTone, theme: HardwareTheme) async throws
    func scheduleTestRing(inSeconds seconds: TimeInterval, descriptor: AlarmDescriptor, theme: HardwareTheme) async throws
    func stopAlarm(id: UUID) async throws
    func cancelAlarm(id: UUID) async throws
    func syncAlarms(_ descriptors: [AlarmDescriptor], previousSignatures: [UUID: String], theme: HardwareTheme) async throws -> [UUID: String]
}

enum DetentAlarmError: LocalizedError {
    case permissionDenied, alerting, missingSlot, expired

    var errorDescription: String? {
        switch self {
        case .permissionDenied: "Allow alarms for DETENT in Settings, then flip the switch again."
        case .alerting: "Disarm the ringing alarm before changing it."
        case .missingSlot: "Open DETENT to select an alarm."
        case .expired: "The wake check window has ended."
        }
    }
}

enum AlarmSync {
    static let testID = UUID(uuidString: "44455454-0000-4000-8000-000000000001")!

    static func reconcile(_ driver: any AlarmSchedulingProtocol, _ descriptors: [AlarmDescriptor],
                          _ signatures: [UUID: String], _ theme: HardwareTheme) async throws -> [UUID: String] {
        let records = try await driver.activeSystemAlarms()
        let alerting = Set(records.filter { $0.state == .alerting }.map(\.id))
        let present = Set(records.map(\.id))
        let desired = Set(descriptors.filter(\.isEnabled).map(\.id))
        var result = signatures.filter { alerting.contains($0.key) }
        for alarm in descriptors where alarm.isEnabled && !alerting.contains(alarm.id) {
            let signature = alarm.configSignature + "|theme:" + theme.rawValue
            if signatures[alarm.id] != signature || !present.contains(alarm.id) {
                try await driver.schedulePrimaryAlarm(alarm, theme: theme)
            }
            result[alarm.id] = signature
        }
        for id in present.subtracting(desired).subtracting(alerting)
            where id != testID && !AlarmUUIDFactory.isWakeCheckUUID(id) {
            try await driver.cancelAlarm(id: id)
        }
        return result
    }
}
