import UIKit

@MainActor enum AlternateIconManager {
    enum IconError: LocalizedError {
        case unavailable
        var errorDescription: String? { "Alternate icons are unavailable on this device." }
    }

    static func setIcon(for theme: HardwareTheme) async throws {
        let app = UIApplication.shared
        guard app.supportsAlternateIcons else { throw IconError.unavailable }
        guard app.alternateIconName != theme.alternateIconName else { return }
        try await app.setAlternateIconName(theme.alternateIconName)
    }
}
