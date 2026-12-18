import AlarmKit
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
    var pending: PendingDisarmPayload?
    var wake: PendingWakeCheck?
    var permissionRecovery = false
    private var updates: Task<Void, Never>?
    private var checkTimer: Task<Void, Never>?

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

    func observe(_ model: ConsoleViewModel) {
        updates?.cancel()
        updates = Task { [weak self, weak model] in
            guard let model else { return }
            await self?.inspect(model)
            model.applyControlChange()
            model.synchronize()
            guard !model.services.testing else { return }
            for await _ in AlarmManager.shared.alarmUpdates {
                guard !Task.isCancelled else { return }
                await self?.inspect(model)
            }
        }
    }

    func suspend() {
        updates?.cancel()
        updates = nil
        checkTimer?.cancel()
    }

    func inspect(_ model: ConsoleViewModel) async {
        let store = model.services.store
        let alarms = try? await model.services.scheduler.activeSystemAlarms()
        if store.consumePendingDisarm() == nil, let ringing = alarms?.first(where: { $0.state == .alerting }) {
            store.recordPendingDisarm(alarmID: ringing.id, requiresAudioHandover: false, firedAt: .now)
        }
        if let payload = store.consumePendingDisarm() {
            panel = nil
            pending = payload
            wake = nil
            return
        }
        checkTimer?.cancel()
        guard let check = store.pendingWakeCheck() else { wake = nil; return }
        let left = check.deadline.timeIntervalSinceNow
        if left > AppConstants.wakeCheckConfirmWindowSeconds {
            checkTimer = Task { [weak self, weak model] in
                do { try await Task.sleep(for: .seconds(left - AppConstants.wakeCheckConfirmWindowSeconds)) }
                catch { return }
                if let model { await self?.inspect(model) }
            }
        } else if left > 0 {
            panel = nil
            wake = check
        } else { wake = nil }
    }
}
