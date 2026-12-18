import SwiftUI

@MainActor @Observable final class WindDownViewModel {
    private(set) var deadline: Date?
    private(set) var preview = false
    private var timer: Task<Void, Never>?
    private var mixUpdate: Task<Void, Never>?
    var running: Bool { deadline != nil }

    func remaining(at now: Date) -> Int { max(0, Int(ceil(deadline?.timeIntervalSince(now) ?? 0))) }

    func adjust(_ model: ConsoleViewModel) {
        if !running { start(model, dock: false); return }
        let prefs = model.prefs
        let values = (Float(prefs.windDownBrownLevel), Float(prefs.windDownRainLevel), Float(prefs.windDownFanLevel))
        mixUpdate?.cancel()
        mixUpdate = Task {
            guard !Task.isCancelled else { return }
            await model.services.audio.setMix(brown: values.0, rain: values.1, fan: values.2)
        }
    }

    func start(_ model: ConsoleViewModel, dock: Bool) {
        let prefs = model.prefs
        let duration = model.isPro ? prefs.windDownDurationMinutes * 60 : AppConstants.windDownFreePreviewSeconds
        preview = !model.isPro
        deadline = Date().addingTimeInterval(Double(duration))
        timer?.cancel()
        timer = Task { [weak self, weak model] in
            guard let self, let model, !Task.isCancelled else { return }
            do {
                try await model.services.audio.startWindDown(duration: Double(duration),
                    brown: Float(prefs.windDownBrownLevel), rain: Float(prefs.windDownRainLevel), fan: Float(prefs.windDownFanLevel))
                try Task.checkCancellation()
                if dock {
                    model.save()
                    model.router.panel = .dock
                }
                try await Task.sleep(for: .seconds(duration))
                self.deadline = nil
                if self.preview && !model.router.showRitual { model.router.upgrade = .windDown }
            } catch is CancellationError { return }
            catch {
                self.deadline = nil
                model.router.issue = error.localizedDescription
            }
        }
    }

    func stop() {
        timer?.cancel()
        timer = nil
        mixUpdate?.cancel()
        deadline = nil
        Task { await ProceduralAudioEngine.shared.stopWindDown() }
    }
}
