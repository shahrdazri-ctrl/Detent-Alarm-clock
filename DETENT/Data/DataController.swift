import Foundation
import SwiftData
import OSLog

@MainActor enum DataController {
    static func makeContainer(inMemory: Bool, arguments: [String] = ProcessInfo.processInfo.arguments) throws -> ModelContainer {
        let schema = Schema([AlarmModel.self, WakeLogEntry.self, UserPreferencesModel.self])
        let container: ModelContainer
        if inMemory || arguments.contains(AppConstants.LaunchArgument.uiTestMode) {
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            container = try ModelContainer(for: schema, configurations: [config])
        } else {
            do {
                let config = ModelConfiguration("DETENTStore", schema: schema,
                    cloudKitDatabase: .private(AppConstants.iCloudContainerID))
                container = try ModelContainer(for: schema, configurations: [config])
            } catch {
                Logger(subsystem: AppConstants.mainBundleID, category: "Persistence")
                    .notice("Using local storage after CloudKit initialization error: \(error.localizedDescription, privacy: .private)")
                let local = ModelConfiguration("DETENTStore", schema: schema, cloudKitDatabase: .none)
                container = try ModelContainer(for: schema, configurations: [local])
            }
        }
        let context = container.mainContext
        try reconcile(context)
        if arguments.contains(AppConstants.LaunchArgument.seedHistory),
           try context.fetchCount(FetchDescriptor<WakeLogEntry>()) == 0 {
            seedHistory(context, now: .now, calendar: .current)
            try context.save()
        }
        return container
    }

    static func reconcile(_ context: ModelContext) throws {
        let alarms = try context.fetch(FetchDescriptor<AlarmModel>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))
        var slots = Set<Int>()
        for alarm in alarms where !slots.insert(alarm.slotNumber).inserted { context.delete(alarm) }
        if !slots.contains(1) { context.insert(AlarmModel()) }
        let preferences = try context.fetch(FetchDescriptor<UserPreferencesModel>())
        if preferences.isEmpty { context.insert(UserPreferencesModel()) }
        for extra in preferences.dropFirst() { context.delete(extra) }
        try context.save()
    }

    static func seedHistory(_ context: ModelContext, now: Date, calendar: Calendar) {
        for offset in 0..<28 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: now),
                  let fire = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: day) else { continue }
            let entry = WakeLogEntry()
            entry.alarmID = AlarmUUIDFactory.makePrimaryUUID(slotNumber: 1)
            entry.localDayKey = AlarmScheduleCalculator.dayKey(for: day, calendar: calendar)
            entry.scheduledFireDate = fire
            entry.snoozeCount = offset == 14 || offset == 23 ? 1 : 0
            entry.disarmDurationSeconds = [5.8, 13.0, 8.0, 10.8][offset % 4]
            entry.disarmedAt = fire.addingTimeInterval(entry.disarmDurationSeconds + Double(entry.snoozeCount * 300))
            context.insert(entry)
        }
    }
}
