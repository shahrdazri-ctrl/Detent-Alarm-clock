import SwiftUI
import StoreKit

public enum PaywallTriggerContext: Sendable, Equatable {
    case onboarding
    case multipleAlarms
    case proTheme(HardwareTheme)
    case proDisarm
    case proChimes
    case windDown
    case dayThreeStreak
    case settings

    public var eyebrow: String {
        switch self {
        case .onboarding: return "DETENT PRO"
        case .multipleAlarms: return "UNLIMITED SLOTS"
        case .proTheme: return "HARDWARE CHASSIS"
        case .proDisarm: return "MECHANICAL DISARM"
        case .proChimes: return "ACOUSTIC SUNRISE"
        case .windDown: return "BEDTIME WIND-DOWN"
        case .dayThreeStreak: return "3-DAY FIRST-RING STREAK"
        case .settings: return "DETENT PRO"
        }
    }

    public var headline: String {
        switch self {
        case .onboarding: return "OWN YOUR MORNINGS."
        case .multipleAlarms: return "ADD UNLIMITED ALARMS."
        case .proTheme(let t): return "UNLOCK \(t.displayName)."
        case .proDisarm: return "UNLOCK ALL 3 RITUALS."
        case .proChimes: return "UNLOCK ALL 6 CHIMES."
        case .windDown: return "DRIFT OFF. WAKE SHARP."
        case .dayThreeStreak: return "YOU'RE ON A ROLL."
        case .settings: return "UPGRADE YOUR INSTRUMENT."
        }
    }

    public var subheadline: String {
        switch self {
        case .onboarding:
            return "Zero ads. Zero weekly traps. Built like real precision hardware."
        case .multipleAlarms:
            return "Weekday wake, gym, naps & flights — privately synced via iCloud."
        case .proTheme:
            return "Includes all 4 Dieter Rams & OP-1 chassis + matching Home Screen icons."
        case .proDisarm:
            return "Safe-Cracker, 4-Switch Breaker Panel, Dual-Hold Ignition & 5-Min Wake Check."
        case .proChimes:
            return "Hand-synthesized harmonic wake chimes from Warm Marimba to Heavy Brass."
        case .windDown:
            return "3-fader procedural Brown Drone, Warm Rain & Fan Hum with automatic fade-out."
        case .dayThreeStreak:
            return "Lock in Founding Lifetime pricing or start 7 days free to unlock everything."
        case .settings:
            return "Unlock every chassis, ritual, acoustic chime, and bedtime soundscape."
        }
    }
}
