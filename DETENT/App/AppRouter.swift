import SwiftUI

enum ConfigTab: String, CaseIterable, Identifiable {
    case tone = "TONE", disarm = "DISARM", failsafe = "FAILSAFE"
    var id: String { rawValue }
}

@MainActor @Observable final class AppRouter {
    enum Panel: String, Identifiable {
        case settings, telemetry, config, dock, windDown
        var id: String { rawValue }
    }
    var panel: Panel?
    var tab = ConfigTab.tone
    var upgrade: PaywallTriggerContext?
    var issue: String?
    var audition: DisarmType?

    func configure(_ section: ConfigTab) {
        tab = section
        panel = .config
    }

    func open(_ url: URL) {
        guard url.scheme == AppConstants.DeepLink.scheme else { return }
        switch url.host {
        case AppConstants.DeepLink.consoleHost: panel = nil
        case AppConstants.DeepLink.windDownHost: panel = .windDown
        case AppConstants.DeepLink.telemetryHost: panel = .telemetry
        default: break
        }
    }
}
