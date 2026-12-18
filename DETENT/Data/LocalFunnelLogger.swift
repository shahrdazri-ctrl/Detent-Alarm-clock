import Foundation
import Observation

@MainActor @Observable final class LocalFunnelLogger {
    enum Event: String {
        case onboardingDialSpun = "onboarding_dial_spun"
        case onboardingSafeCracked = "onboarding_safe_cracked"
        case alarmkitGranted = "alarmkit_granted"
        case paywallViewed = "paywall_viewed"
        case purchaseCompleted = "purchase_completed"
        case cleanWakeLogged = "clean_wake_logged"
    }

    static let shared = LocalFunnelLogger()
    private(set) var events: [(Date, Event)] = []

    static func log(_ event: Event) {
        #if DEBUG
        if shared.events.count >= 200 { shared.events.removeFirst() }
        shared.events.append((.now, event))
        #endif
    }
}
