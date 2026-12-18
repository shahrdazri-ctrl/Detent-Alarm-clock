import SwiftUI
import SwiftData

@MainActor struct TelemetryViewModel {
    let summary: StreakSummary
    let logs: [WakeLogEntry]
    init(_ model: ConsoleViewModel) {
        summary = model.streaks
        logs = (try? model.context.fetch(FetchDescriptor<WakeLogEntry>(sortBy: [SortDescriptor(\.disarmedAt, order: .reverse)]))) ?? []
    }
    func row(_ entry: WakeLogEntry) -> String {
        let date = entry.disarmedAt.formatted(.dateTime.month(.abbreviated).day().hour().minute()).uppercased()
        let kind = DisarmType(rawValue: entry.disarmTypeRaw)?.displayName ?? "WAKE"
        return "\(date) · \(kind) · " + String(format: "%.1fs", entry.disarmDurationSeconds) + (entry.isCleanFirstRing ? " · FIRST RING" : " · MISS")
    }
    func detail(_ key: String) -> String {
        logs.first { $0.localDayKey == key }.map(row) ?? key
    }
}
