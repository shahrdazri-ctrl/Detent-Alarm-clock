import Foundation
import SwiftData

@Model
final class UserPreferencesModel {
    var id: String = "singleton_prefs"
    var selectedThemeRaw: String = HardwareTheme.dieterChalk.rawValue
    var soundFXEnabled: Bool = true
    var hapticsEnabled: Bool = true
    var use24HourClock: Bool = false
    var hasCompletedOnboarding: Bool = false
    var hasDismissedDayThreeBanner: Bool = false
    var hasRequestedReview: Bool = false
    var windDownBrownLevel: Double = 0.65
    var windDownRainLevel: Double = 0.35
    var windDownFanLevel: Double = 0.0
    var windDownDurationMinutes: Int = 30
    var nightstandDimLevel: Double = 0.72
    var autoLandscapeDockEnabled: Bool = true

    init(locale: Locale = .current) {
        use24HourClock = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale)?.contains("H") == true
    }
}
