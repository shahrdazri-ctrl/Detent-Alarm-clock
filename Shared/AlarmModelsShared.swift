import Foundation

public enum HardwareTheme: String, Codable, Hashable, CaseIterable, Sendable, Identifiable {
    case dieterChalk = "chalk"
    case matteGraphite = "graphite"
    case fieldAmber = "amber"
    case op1Silver = "op1"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dieterChalk: return "DIETER CHALK"
        case .matteGraphite: return "MATTE GRAPHITE"
        case .fieldAmber: return "FIELD AMBER"
        case .op1Silver: return "OP-1 SILVER"
        }
    }

    public var modelCode: String {
        switch self {
        case .dieterChalk: return "AB-01 / CHALK"
        case .matteGraphite: return "TI-02 / GRAPHITE"
        case .fieldAmber: return "OL-03 / AMBER"
        case .op1Silver: return "TE-04 / SILVER"
        }
    }

    public var isPro: Bool {
        self != .dieterChalk
    }

    /// Maps to Info.plist CFBundleAlternateIcons key (nil = primary AppIcon)
    public var alternateIconName: String? {
        switch self {
        case .dieterChalk: return nil
        case .matteGraphite: return "AppIconGraphite"
        case .fieldAmber: return "AppIconAmber"
        case .op1Silver: return "AppIconOP1"
        }
    }
}

public enum DisarmType: String, Codable, Hashable, CaseIterable, Sendable, Identifiable {
    case safeCracker = "safecracker"
    case breakerPanel = "breaker"
    case dualHold = "dualhold"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .safeCracker: return "SAFE-CRACKER"
        case .breakerPanel: return "BREAKER PANEL"
        case .dualHold: return "DUAL-HOLD"
        }
    }

    public var shortTag: String {
        switch self {
        case .safeCracker: return "DIAL LOCK"
        case .breakerPanel: return "4-SWITCH"
        case .dualHold: return "2-THUMB"
        }
    }

    public var summaryCopy: String {
        switch self {
        case .safeCracker:
            return "Spin left and right through 3 mechanical tumblers until each pin locks."
        case .breakerPanel:
            return "Flip 4 illuminated industrial circuit breakers in the exact sequence shown."
        case .dualHold:
            return "Hold both thumbs steady on recessed ignition pads until the turbine spins up."
        }
    }

    public var isPro: Bool {
        self != .safeCracker
    }
}

public enum DisarmDifficulty: String, Codable, Hashable, CaseIterable, Sendable, Identifiable {
    case light = "light"
    case standard = "standard"
    case heavy = "heavy"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .light: return "LIGHT"
        case .standard: return "STANDARD"
        case .heavy: return "HEAVY SLEEPER"
        }
    }

    /// Safe-Cracker tumbler count
    public var safeTumblerCount: Int {
        switch self {
        case .light: return 2
        case .standard: return 3
        case .heavy: return 4
        }
    }

    /// Safe-Cracker tick tolerance (plus/minus ticks out of 60)
    public var safeToleranceTicks: Int {
        switch self {
        case .light: return 2
        case .standard: return 1
        case .heavy: return 1
        }
    }

    /// Breaker Panel sequence length
    public var breakerSequenceLength: Int {
        switch self {
        case .light: return 4
        case .standard: return 5
        case .heavy: return 6
        }
    }

    /// Dual-Hold required continuous seconds
    public var dualHoldRequiredSeconds: TimeInterval {
        switch self {
        case .light: return 3.0
        case .standard: return 5.0
        case .heavy: return 7.5
        }
    }
}

public enum SnoozeMode: String, Codable, Hashable, CaseIterable, Sendable, Identifiable {
    case off = "off"
    case onceFiveMin = "once_5m"
    case standardNineMin = "std_9m"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off: return "NO SNOOZE"
        case .onceFiveMin: return "1× 5 MIN"
        case .standardNineMin: return "9 MIN"
        }
    }

    public var durationSeconds: TimeInterval? {
        switch self {
        case .off: return nil
        case .onceFiveMin: return 300
        case .standardNineMin: return 540
        }
    }
}

public enum AlarmTone: String, Codable, Hashable, CaseIterable, Sendable, Identifiable {
    case dieterPulse = "dieter_pulse"
    case warmMarimba = "warm_marimba"
    case analogQuartz = "analog_quartz"
    case alpineBell = "alpine_bell"
    case tapeChord = "tape_chord"
    case heavyBrass = "heavy_brass"

    public var id: String { rawValue }

    public var bundleFilename: String { "\(rawValue).caf" }

    public var displayName: String {
        switch self {
        case .dieterPulse: return "DIETER PULSE"
        case .warmMarimba: return "WARM MARIMBA"
        case .analogQuartz: return "ANALOG QUARTZ"
        case .alpineBell: return "ALPINE BELL"
        case .tapeChord: return "TAPE CHORD"
        case .heavyBrass: return "HEAVY BRASS"
        }
    }

    public var subtitle: String {
        switch self {
        case .dieterPulse: return "Classic Braun harmonic double-pulse"
        case .warmMarimba: return "Rosewood mallet acoustic sunrise"
        case .analogQuartz: return "Crisp Swiss piezo watch chime"
        case .alpineBell: return "FM metallic bell shimmer"
        case .tapeChord: return "OP-1 warm analog Major-9th swell"
        case .heavyBrass: return "Deep-sleeper rhythmic brass fifths"
        }
    }

    public var isPro: Bool {
        switch self {
        case .dieterPulse, .warmMarimba: return false
        default: return true
        }
    }
}

/// Bitmask storing repeating weekdays (Bit 0 = Sunday ... Bit 6 = Saturday, matching Calendar weekday 1...7)
public struct WeekdayMask: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue & 0b0111_1111 }

    public static let sunday    = WeekdayMask(rawValue: 1 << 0)
    public static let monday    = WeekdayMask(rawValue: 1 << 1)
    public static let tuesday   = WeekdayMask(rawValue: 1 << 2)
    public static let wednesday = WeekdayMask(rawValue: 1 << 3)
    public static let thursday  = WeekdayMask(rawValue: 1 << 4)
    public static let friday    = WeekdayMask(rawValue: 1 << 5)
    public static let saturday  = WeekdayMask(rawValue: 1 << 6)

    public static let weekdays: WeekdayMask = [.monday, .tuesday, .wednesday, .thursday, .friday]
    public static let weekends: WeekdayMask = [.saturday, .sunday]
    public static let everyDay: WeekdayMask = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
    public static let none: WeekdayMask = []

    /// Ordered Monday -> Sunday for modern industrial UI pills
    public static let displayOrder: [(mask: WeekdayMask, short: String, letter: String, calendarWeekday: Int)] = [
        (.monday,    "MON", "M", 2),
        (.tuesday,   "TUE", "T", 3),
        (.wednesday, "WED", "W", 4),
        (.thursday,  "THU", "T", 5),
        (.friday,    "FRI", "F", 6),
        (.saturday,  "SAT", "S", 7),
        (.sunday,    "SUN", "S", 1)
    ]

    public var calendarWeekdays: [Int] {
        Self.displayOrder.compactMap { contains($0.mask) ? $0.calendarWeekday : nil }
    }

    public var summaryLabel: String {
        if self == .everyDay { return "EVERY DAY" }
        if self == .weekdays { return "WEEKDAYS" }
        if self == .weekends { return "WEEKENDS" }
        if isEmpty { return "ONCE" }
        return Self.displayOrder.compactMap { contains($0.mask) ? $0.short : nil }.joined(separator: " ")
    }
}

/// Immutable Sendable DTO mirroring SwiftData AlarmModel across actor boundaries
public struct AlarmDescriptor: Codable, Hashable, Sendable, Identifiable {
    public let id: UUID
    public let slotNumber: Int
    public var label: String
    public var hour: Int         // 0...23
    public var minute: Int       // 0...59
    public var weekdayMask: WeekdayMask
    public var isEnabled: Bool
    public var tone: AlarmTone
    public var disarmType: DisarmType
    public var difficulty: DisarmDifficulty
    public var snoozeMode: SnoozeMode
    public var wakeCheckEnabled: Bool

    /// Deterministic hash string used to detect AlarmKit configuration drift
    public var configSignature: String {
        "v\(AppConstants.alarmPresentationVersion)|\(hour):\(minute)|w\(weekdayMask.rawValue)|\(tone.rawValue)|\(disarmType.rawValue)|\(difficulty.rawValue)|\(snoozeMode.rawValue)|wc\(wakeCheckEnabled ? 1 : 0)|\(label)"
    }
}
