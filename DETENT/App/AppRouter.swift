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
    var landscapeDock = false
    var tab = ConfigTab.tone
    var upgrade: PaywallTriggerContext?
    var issue: String?
    var audition: DisarmType?
    var victory: Victory?
    var snoozes: [UUID: Int] = [:]
    private var counting = Set<UUID>()
    var showRitual: Bool { pending != nil || wake != nil || audition != nil || victory != nil }

    func launchPreview(_ model: ConsoleViewModel) {
        #if DEBUG
        guard model.services.testing else { return }
        let args = model.services.arguments
        if args.contains("-UITEST_ARMED") {
            model.active.minute = 30
            model.active.isEnabled = true
            model.publish()
        }
        if args.contains("-UITEST_NIGHT") {
            model.active.hour = 22
            model.active.minute = 45
            model.active.label = "NIGHT SHIFT"
        }
        if args.contains(AppConstants.LaunchArgument.forceNightstand) { panel = .dock }
        if args.contains(AppConstants.LaunchArgument.forceWindDown) { panel = .windDown }
        model.prefs.hasCompletedOnboarding = args.contains(AppConstants.LaunchArgument.skipOnboarding)
        if args.contains(AppConstants.LaunchArgument.forceSettings) { panel = .settings }
        if args.contains(AppConstants.LaunchArgument.forceTelemetry) { panel = .telemetry }
        if args.contains(AppConstants.LaunchArgument.forcePaywall) { upgrade = .settings }
        let prefix = AppConstants.LaunchArgument.forceDisarmPrefix
        if let arg = args.first(where: { $0.hasPrefix(prefix) }) {
            audition = DisarmType(rawValue: String(arg.dropFirst(prefix.count)))
        } else if args.contains(AppConstants.LaunchArgument.forceVictory) {
            let entry = WakeLogEntry()
            entry.disarmDurationSeconds = 9.4
            victory = Victory(entry: entry, practice: false)
        } else if args.contains(AppConstants.LaunchArgument.forceWakeCheck) {
            model.services.store.recordPendingWakeCheck(alarmID: model.active.id, deadline: Date().addingTimeInterval(90))
        }
        #endif
    }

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
        if let alarms {
            let current = Set(alarms.filter { $0.state == .countdown || $0.state == .paused }.map(\.id))
            for id in current.subtracting(counting) { snoozes[id, default: 0] += 1 }
            counting = current
        }
        if store.consumePendingDisarm() == nil, let ringing = alarms?.first(where: { $0.state == .alerting }) {
            store.recordPendingDisarm(alarmID: ringing.id, requiresAudioHandover: false, firedAt: .now)
        }
        if let payload = store.consumePendingDisarm() {
            if model.mixer.running { model.mixer.stop() }
            panel = nil
            permissionRecovery = false
            audition = nil
            victory = nil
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
