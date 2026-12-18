import Testing
import Foundation
@testable import DETENT

@Suite struct AlarmKitManagerTests {
    let mock = MockAlarmScheduler()
    let store = AppGroupStore(suiteName: UUID().uuidString)
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    var checks: WakeCheckCoordinator { .init(scheduler: mock, store: store, notifications: false) }

    func alarm(_ slot: Int = 1, enabled: Bool = true) -> AlarmDescriptor {
        AlarmDescriptor(id: AlarmUUIDFactory.makePrimaryUUID(slotNumber: slot), slotNumber: slot, label: "GYM",
            hour: 7, minute: 0, weekdayMask: .weekdays, isEnabled: enabled, tone: .dieterPulse,
            disarmType: .safeCracker, difficulty: .standard, snoozeMode: .off, wakeCheckEnabled: true)
    }

    @Test func testSyncSchedulesOnlyEnabledAlarms() async throws {
        let ids = try await mock.syncAlarms([alarm(), alarm(2), alarm(3, enabled: false)],
            previousSignatures: [:], theme: .dieterChalk)
        #expect(ids.count == 2)
        let scheduled = await mock.scheduled
        #expect(scheduled == [alarm().id, alarm(2).id])
    }

    @Test func testSyncSkipsUnchangedConfigSignature() async throws {
        let first = try await mock.syncAlarms([alarm()], previousSignatures: [:], theme: .dieterChalk)
        _ = try await mock.syncAlarms([alarm()], previousSignatures: first, theme: .dieterChalk)
        let count = await mock.scheduled.count
        #expect(count == 1)
    }

    @Test func testSyncReschedulesWhenTimeOrToneOrThemeChanges() async throws {
        var a = alarm()
        var previous = try await mock.syncAlarms([a], previousSignatures: [:], theme: .dieterChalk)
        a.tone = .warmMarimba
        previous = try await mock.syncAlarms([a], previousSignatures: previous, theme: .dieterChalk)
        a.minute = 20
        previous = try await mock.syncAlarms([a], previousSignatures: previous, theme: .dieterChalk)
        _ = try await mock.syncAlarms([a], previousSignatures: previous, theme: .fieldAmber)
        let count = await mock.scheduled.count
        #expect(count == 4)
    }

    @Test func testSyncNEVERCancelsActivelyAlertingAlarm() async throws {
        await mock.seed(alarm().id, .alerting)
        _ = try await mock.syncAlarms([alarm(enabled: false)], previousSignatures: [:], theme: .dieterChalk)
        _ = try await mock.syncAlarms([alarm()], previousSignatures: [:], theme: .fieldAmber)
        let cancelled = await mock.cancelled
        let scheduled = await mock.scheduled
        #expect(cancelled.isEmpty && scheduled.isEmpty)
    }

    @Test func testSyncCancelsDisabledNonAlertingAlarm() async throws {
        await mock.seed(alarm().id, .scheduled)
        await mock.seed(AlarmUUIDFactory.makeWakeCheckUUID(forPrimaryID: alarm().id), .scheduled)
        _ = try await mock.syncAlarms([alarm(enabled: false)], previousSignatures: [:], theme: .dieterChalk)
        let cancelled = await mock.cancelled
        #expect(cancelled == [alarm().id])
    }

    @Test func testStopIntentRecordsAudioHandoverFlagInAppGroup() {
        AlarmStopIntent(alarmIDString: alarm().id.uuidString, toneRaw: "dieter_pulse").record(in: store)
        #expect(store.consumePendingDisarm()?.requiresAudioHandover == true)
    }

    @Test func testOpenDisarmIntentDoesNotForceHandoverBeforeForeground() {
        OpenDisarmIntent(alarmIDString: alarm().id.uuidString, toneRaw: "dieter_pulse").record(in: store)
        #expect(store.consumePendingDisarm()?.requiresAudioHandover == false)
    }

    @Test func testWakeCheckSchedulesDeterministicBackupUUID() async throws {
        try await checks.begin(alarm(), theme: .dieterChalk, now: now)
        let date = await mock.backupDate
        let id = await mock.scheduled.first
        #expect(date == now.addingTimeInterval(390))
        #expect(id == AlarmUUIDFactory.makeWakeCheckUUID(forPrimaryID: alarm().id))
    }

    @Test func testWakeCheckConfirmationCancelsBackupAlarm() async throws {
        try await checks.begin(alarm(), theme: .dieterChalk, now: now)
        let pending = try #require(store.pendingWakeCheck())
        try await checks.confirm(pending, now: now.addingTimeInterval(320))
        let cancelled = await mock.cancelled
        #expect(cancelled == [AlarmUUIDFactory.makeWakeCheckUUID(forPrimaryID: alarm().id)])
        #expect(store.pendingWakeCheck() == nil)
    }

    @Test func testAuthorizationDeniedThrowsTypedError() async throws {
        let denied = MockAlarmScheduler(status: .denied)
        do {
            try await denied.schedulePrimaryAlarm(alarm(), theme: .fieldAmber)
            Issue.record("Scheduling should require authorization")
        } catch DetentAlarmError.permissionDenied {
            let count = await denied.scheduled.count
            #expect(count == 0)
        }
    }
}
