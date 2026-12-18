import Foundation

actor MockAlarmScheduler: AlarmSchedulingProtocol {
    var status: AlarmAuthStatus
    private(set) var records: [UUID: ScheduledAlarmLifecycleState] = [:]
    private(set) var scheduled: [UUID] = []
    private(set) var cancelled: [UUID] = []
    private(set) var backupDate: Date?

    init(status: AlarmAuthStatus = .authorized) { self.status = status }
    func seed(_ id: UUID, _ state: ScheduledAlarmLifecycleState) { records[id] = state }
    func authorizationStatus() -> AlarmAuthStatus { status }
    func requestAuthorization() -> AlarmAuthStatus { status }
    func activeSystemAlarms() -> [SystemAlarmRecord] { records.map { SystemAlarmRecord(id: $0.key, state: $0.value) } }

    private func insert(_ id: UUID) throws {
        guard status == .authorized else { throw DetentAlarmError.permissionDenied }
        guard records[id] != .alerting else { throw DetentAlarmError.alerting }
        scheduled.append(id)
        records[id] = .scheduled
    }

    func schedulePrimaryAlarm(_ descriptor: AlarmDescriptor, theme: HardwareTheme) throws { try insert(descriptor.id) }
    func scheduleWakeCheckBackup(forPrimaryID primaryID: UUID, fireDate: Date, tone: AlarmTone, theme: HardwareTheme) throws {
        try insert(AlarmUUIDFactory.makeWakeCheckUUID(forPrimaryID: primaryID))
        backupDate = fireDate
    }
    func scheduleTestRing(inSeconds seconds: TimeInterval, descriptor: AlarmDescriptor, theme: HardwareTheme) throws {
        try insert(AlarmSync.testID)
    }
    func stopAlarm(id: UUID) { records[id] = nil }
    func cancelAlarm(id: UUID) throws {
        guard records[id] != .alerting else { throw DetentAlarmError.alerting }
        cancelled.append(id)
        records[id] = nil
    }
    func syncAlarms(_ descriptors: [AlarmDescriptor], previousSignatures: [UUID: String],
                    theme: HardwareTheme) async throws -> [UUID: String] {
        try await AlarmSync.reconcile(self, descriptors, previousSignatures, theme)
    }
}
