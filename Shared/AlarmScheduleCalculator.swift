import Foundation

public struct WakeLogSnapshot: Codable, Hashable, Sendable {
    public let localDayKey: String
    public let disarmDurationSeconds: Double
    public let snoozeCount: Int
    public let usedEmergencyOverride: Bool
    public let passedWakeCheck: Bool

    public init(
        localDayKey: String,
        disarmDurationSeconds: Double,
        snoozeCount: Int,
        usedEmergencyOverride: Bool,
        passedWakeCheck: Bool
    ) {
        self.localDayKey = localDayKey
        self.disarmDurationSeconds = disarmDurationSeconds
        self.snoozeCount = snoozeCount
        self.usedEmergencyOverride = usedEmergencyOverride
        self.passedWakeCheck = passedWakeCheck
    }

    public var isCleanFirstRing: Bool {
        snoozeCount == 0 && !usedEmergencyOverride && passedWakeCheck
    }
}

public enum DotMatrixCellState: String, Codable, Hashable, Sendable {
    case cleanFirstRing
    case snoozedOrOverridden
    case noAlarm
    case todayPending
}

public struct DotMatrixCell: Codable, Hashable, Sendable, Identifiable {
    public var id: String { dayKey }
    public let dayKey: String
    public let state: DotMatrixCellState
}

public struct StreakSummary: Sendable, Equatable {
    public let currentStreak: Int
    public let longestStreak: Int
    public let totalCleanWakes: Int
    public let averageDisarmSeconds: Double
    public let personalBestSeconds: Double?
    public let ninetyDayGrid: [DotMatrixCell]
}

public enum AlarmUUIDFactory: Sendable {
    public static func makePrimaryUUID(slotNumber: Int, discriminator: UInt32 = 0) -> UUID {
        let clampedSlot = UInt64(max(1, min(slotNumber, 0xFFFF)))
        let low48: UInt64 = (clampedSlot << 32) | UInt64(discriminator)
        let suffix = String(format: "%012llX", low48 & 0xFFFF_FFFF_FFFF)
        return UUID(uuidString: "\(AppConstants.primaryAlarmUUIDPrefix)\(suffix)") ?? UUID()
    }

    public static func makeWakeCheckUUID(forPrimaryID primaryID: UUID) -> UUID {
        let parts = primaryID.uuidString.uppercased().split(separator: "-")
        let suffix = parts.last.map(String.init) ?? "000000000001"
        return UUID(uuidString: "\(AppConstants.wakeCheckUUIDPrefix)\(suffix)") ?? UUID()
    }

    public static func isWakeCheckUUID(_ id: UUID) -> Bool {
        id.uuidString.uppercased().hasPrefix(AppConstants.wakeCheckUUIDPrefix)
    }
}

public enum AlarmScheduleCalculator: Sendable {
    public static func dayKey(for date: Date, calendar: Calendar) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2027, comps.month ?? 1, comps.day ?? 1)
    }

    public static func nextFireDate(
        hour: Int,
        minute: Int,
        weekdayMask: WeekdayMask,
        after now: Date,
        calendar: Calendar
    ) -> Date? {
        let safeHour = max(0, min(23, hour))
        let safeMinute = max(0, min(59, minute))

        if weekdayMask.isEmpty {
            let todayStart = calendar.startOfDay(for: now)
            var matching = DateComponents()
            matching.hour = safeHour
            matching.minute = safeMinute
            matching.second = 0

            // Find exact candidate on today's calendar day handling DST gaps & repeats safely
            if let todayCandidate = calendar.nextDate(
                after: todayStart.addingTimeInterval(-1),
                matching: matching,
                matchingPolicy: .nextTimePreservingSmallerComponents,
                repeatedTimePolicy: .first,
                direction: .forward
            ), todayCandidate > now {
                return todayCandidate
            }
            guard let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart) else {
                return nil
            }
            return calendar.nextDate(
                after: tomorrowStart.addingTimeInterval(-1),
                matching: matching,
                matchingPolicy: .nextTimePreservingSmallerComponents,
                repeatedTimePolicy: .first,
                direction: .forward
            )
        }

        let allowedWeekdays = Set(weekdayMask.calendarWeekdays)
        let todayStart = calendar.startOfDay(for: now)
        for dayOffset in 0...7 {
            guard let dayStart = calendar.date(byAdding: .day, value: dayOffset, to: todayStart) else {
                continue
            }
            let weekday = calendar.component(.weekday, from: dayStart)
            guard allowedWeekdays.contains(weekday) else { continue }

            var matching = DateComponents()
            matching.hour = safeHour
            matching.minute = safeMinute
            matching.second = 0

            if let candidate = calendar.nextDate(
                after: dayStart.addingTimeInterval(-1),
                matching: matching,
                matchingPolicy: .nextTimePreservingSmallerComponents,
                repeatedTimePolicy: .first,
                direction: .forward
            ), calendar.isDate(candidate, inSameDayAs: dayStart), candidate > now {
                return candidate
            }
        }
        return nil
    }

    public static func countdownString(until fireDate: Date, from now: Date) -> String {
        let totalSeconds = max(0, Int(fireDate.timeIntervalSince(now)))
        if totalSeconds < 60 {
            return "RINGING IN <1M"
        }
        var totalMinutes = totalSeconds / 60
        if totalSeconds % 60 >= 30 && totalMinutes < 24 * 60 - 1 {
            totalMinutes += 1
        }
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours == 0 {
            return "RINGING IN \(minutes)M"
        }
        return "RINGING IN \(hours)H \(minutes)M"
    }

    public static func calculateStreaks(
        entries: [WakeLogSnapshot],
        today: Date,
        calendar: Calendar
    ) -> StreakSummary {
        let grouped = Dictionary(grouping: entries, by: \.localDayKey)
        var dayStates: [String: DotMatrixCellState] = [:]
        for (key, dayEntries) in grouped {
            let allClean = !dayEntries.isEmpty && dayEntries.allSatisfy(\.isCleanFirstRing)
            dayStates[key] = allClean ? .cleanFirstRing : .snoozedOrOverridden
        }

        let todayKey = dayKey(for: today, calendar: calendar)
        let todayStart = calendar.startOfDay(for: today)

        // Build exact 90-day ascending Dot-Matrix grid (89 days ago -> today)
        var grid: [DotMatrixCell] = []
        grid.reserveCapacity(90)
        for offset in stride(from: -89, through: 0, by: 1) {
            guard let d = calendar.date(byAdding: .day, value: offset, to: todayStart) else { continue }
            let k = dayKey(for: d, calendar: calendar)
            if let existing = dayStates[k] {
                grid.append(DotMatrixCell(dayKey: k, state: existing))
            } else if k == todayKey {
                grid.append(DotMatrixCell(dayKey: k, state: .todayPending))
            } else {
                grid.append(DotMatrixCell(dayKey: k, state: .noAlarm))
            }
        }

        // Compute current streak backwards from today (or yesterday if today hasn't fired yet)
        var currentStreak = 0
        var cursorOffset = 0
        if dayStates[todayKey] == nil {
            cursorOffset = -1
        } else if dayStates[todayKey] == .snoozedOrOverridden {
            currentStreak = 0
            cursorOffset = Int.min
        }

        if cursorOffset != Int.min {
            while true {
                guard let d = calendar.date(byAdding: .day, value: cursorOffset, to: todayStart) else { break }
                let k = dayKey(for: d, calendar: calendar)
                if dayStates[k] == .cleanFirstRing {
                    currentStreak += 1
                    cursorOffset -= 1
                } else {
                    break
                }
            }
        }

        // Compute longest consecutive clean streak across all recorded history
        let sortedCleanKeys = dayStates.filter { $0.value == .cleanFirstRing }.map(\.key).sorted()
        var longestStreak = 0
        var run = 0
        var prevDate: Date?
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"

        for k in sortedCleanKeys {
            guard let parsed = formatter.date(from: k) else { continue }
            if let p = prevDate,
               let expectedNext = calendar.date(byAdding: .day, value: 1, to: p),
               calendar.isDate(parsed, inSameDayAs: expectedNext) {
                run += 1
            } else {
                run = 1
            }
            longestStreak = max(longestStreak, run)
            prevDate = parsed
        }

        let cleanEntries = entries.filter(\.isCleanFirstRing)
        let durations = cleanEntries.map(\.disarmDurationSeconds).filter { $0 > 0 }
        let avg = durations.isEmpty ? 0.0 : durations.reduce(0, +) / Double(durations.count)
        let best = durations.min()

        return StreakSummary(
            currentStreak: currentStreak,
            longestStreak: max(longestStreak, currentStreak),
            totalCleanWakes: cleanEntries.count,
            averageDisarmSeconds: avg,
            personalBestSeconds: best,
            ninetyDayGrid: grid
        )
    }
}
