import Foundation
import SwiftData
import Testing
@testable import DETENT

@Suite struct TelemetryAggregationTests {
    func wake(_ day: Int, _ seconds: Double = 8, snooze: Int = 0, emergency: Bool = false, passed: Bool = true) -> WakeLogSnapshot {
        WakeLogSnapshot(localDayKey: MathEngine.dayKey(for: instant(1, day), calendar: ny),
            disarmDurationSeconds: seconds, snoozeCount: snooze, usedEmergencyOverride: emergency, passedWakeCheck: passed)
    }

    func summary(_ entries: [WakeLogSnapshot]) -> StreakSummary {
        MathEngine.calculateStreaks(entries: entries, today: instant(1, 7), calendar: ny)
    }

    @Test func testStreakCountsConsecutiveCleanDaysEvenBeforeTodayAlarmFires() {
        let result = summary((1...6).map { wake($0) })
        #expect(result.currentStreak == 6)
        #expect(result.ninetyDayGrid.last?.state == .todayPending)
    }
    @Test func testEmergencyOverrideBreaksFirstRingStreak() {
        let result = summary([wake(5), wake(6), wake(7, emergency: true)])
        #expect(result.currentStreak == 0)
        #expect(result.longestStreak == 2)
    }
    @Test func testFailedWakeCheckBreaksFirstRingStreak() {
        let miss = wake(7, passed: false)
        #expect(!miss.isCleanFirstRing)
        #expect(summary([wake(6), miss]).currentStreak == 0)
    }
    @Test func testNinetyDayMatrixAlwaysReturnsExactly90OrderedCells() {
        let keys = summary([]).ninetyDayGrid.map(\.dayKey)
        #expect(Set(keys).count == 90)
        #expect(keys == keys.sorted())
        #expect(keys.last == "2027-01-07")
    }
    @Test func testAverageAndPersonalBestDisarmLatencyComputation() {
        let result = summary([12.0, 8, 5.8, 11.8].map { wake(7, $0) })
        #expect(abs(result.averageDisarmSeconds - 9.4) < 0.001)
        #expect(result.personalBestSeconds == 5.8)
    }
    @Test func testMultipleAlarmsSameDayRequiresAllCleanForGreenDot() {
        #expect(summary([wake(7), wake(7, snooze: 1)]).ninetyDayGrid.last?.state == .snoozedOrOverridden)
    }
    @Test func testGapResetsRun() {
        #expect(summary([wake(4), wake(5), wake(7)]).currentStreak == 1)
    }
    @Test func testEmptyHistory() {
        #expect(summary([]).personalBestSeconds == nil)
        #expect(summary([]).totalCleanWakes == 0)
    }
    @MainActor @Test func testSeedAndReconciliation() throws {
        let container = try DataController.makeContainer(inMemory: true, arguments: [])
        let context = container.mainContext
        let first = try #require(context.fetch(FetchDescriptor<AlarmModel>()).first)
        #expect(first.toDescriptor().weekdayMask == .weekdays)
        #expect(!first.isEnabled)
        context.insert(AlarmModel())
        context.insert(UserPreferencesModel())
        try DataController.reconcile(context)
        let count = try context.fetchCount(FetchDescriptor<AlarmModel>())
        let prefs = try context.fetchCount(FetchDescriptor<UserPreferencesModel>())
        #expect(count == 1)
        #expect(prefs == 1)
        DataController.seedHistory(context, now: instant(1, 7), calendar: ny)
        try context.save()
        let entries = try context.fetch(FetchDescriptor<WakeLogEntry>()).map { $0.snapshot() }
        #expect(entries.count == 28)
        #expect(summary(entries).currentStreak == 14)
        #expect(abs(summary(entries).averageDisarmSeconds - 9.4) < 0.001)
    }
    @Test func testPendingDisarmPersistsUntilSolved() throws {
        let suite = "detent.tests." + UUID().uuidString
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let store = AppGroupStore(suiteName: suite)
        let id = AlarmUUIDFactory.makePrimaryUUID(slotNumber: 1)
        store.recordPendingDisarm(alarmID: id, requiresAudioHandover: true, firedAt: instant(1, 7))
        let payload = try #require(store.consumePendingDisarm())
        #expect(store.consumePendingDisarm() == payload)
        store.clearPendingDisarm(afterSolving: payload)
        #expect(store.consumePendingDisarm() == nil)
    }
}
