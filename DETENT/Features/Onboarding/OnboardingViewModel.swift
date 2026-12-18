import SwiftUI

@MainActor @Observable final class OnboardingViewModel {
    enum Step { case spinDial, crackSafe, requestAlarmKit, foundingPaywall }
    var step = Step.spinDial
    var travel = 0
    var started = Date()
    var success: String?
    var ready: Bool { travel >= 15 }
    func spin(_ minutes: Int, _ velocity: Float, model: ConsoleViewModel) {
        model.step(minutes, velocity)
        let before = ready
        travel += abs(minutes)
        if !before && ready { LocalFunnelLogger.log(.onboardingDialSpun) }
    }
    func solved() {
        LocalFunnelLogger.log(.onboardingSafeCracked)
        success = String(format: "DISARMED IN %.1fs — ZERO ADS, ZERO MATH TORTURE", -started.timeIntervalSinceNow)
        Task {
            await ProceduralAudioEngine.shared.play(.disarmVictoryChord)
            try? await Task.sleep(for: .milliseconds(900))
            if step == .crackSafe { step = .requestAlarmKit }
        }
    }
}
