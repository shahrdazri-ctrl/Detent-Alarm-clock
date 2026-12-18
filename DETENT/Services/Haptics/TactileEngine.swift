import CoreHaptics
import OSLog

@MainActor final class TactileEngine {
    static let shared = TactileEngine()
    private let logger = Logger(subsystem: AppConstants.mainBundleID, category: "Haptics")
    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private var engine: CHHapticEngine?
    private var turbine: (any CHHapticAdvancedPatternPlayer)?
    private var spinning = false
    private var needsStart = true
    var isEnabled = true {
        didSet { if !isEnabled { stopTurbine() } }
    }
    #if DEBUG
    private(set) var playedEventLog = 0
    #endif

    func prepareIfNeeded() {
        guard isEnabled, supported, needsStart else { return }
        do {
            if engine == nil {
                let hardware = try CHHapticEngine()
                hardware.playsHapticsOnly = true
                hardware.stoppedHandler = { [weak self] reason in
                    let code = reason.rawValue
                    Task { @MainActor in
                        self?.logger.notice("Tactile engine stopped \(code)")
                        self?.invalidate()
                    }
                }
                hardware.resetHandler = { [weak self] in
                    Task { @MainActor in
                        self?.invalidate()
                        self?.engine = nil
                        self?.prepareIfNeeded()
                    }
                }
                engine = hardware
            }
            try engine?.start()
            turbine = try engine?.makeAdvancedPlayer(with: HapticEventLibrary.ignitionTurbineContinuous())
            turbine?.loopEnabled = true
            needsStart = false
        } catch { recover(error) }
    }

    private func invalidate() {
        needsStart = true
        turbine = nil
        spinning = false
    }

    private func recover(_ error: Error) {
        invalidate()
        logger.error("Haptic driver error \(error.localizedDescription)")
    }

    func play(_ pattern: @autoclosure () throws -> CHHapticPattern) {
        guard isEnabled else { return }
        #if DEBUG
        playedEventLog += 1
        #endif
        prepareIfNeeded()
        guard !needsStart, let engine else { return }
        do {
            let player = try engine.makePlayer(with: pattern())
            try player.start(atTime: CHHapticTimeImmediate)
        } catch { recover(error) }
    }

    func playRotaryDetent(velocity: Float, isFine: Bool) {
        play(try HapticEventLibrary.rotaryDetent(velocity: velocity, isFine: isFine))
    }

    func updateTurbine(progress: Float) {
        guard isEnabled else { return }
        prepareIfNeeded()
        guard let turbine else { return }
        do {
            if !spinning {
                try turbine.start(atTime: CHHapticTimeImmediate)
                spinning = true
            }
            let p = min(1, max(0, progress))
            try turbine.sendParameters([
                .init(parameterID: .hapticIntensityControl, value: 0.25 + 0.75 * p, relativeTime: 0),
                .init(parameterID: .hapticSharpnessControl, value: -0.35 + 0.80 * p, relativeTime: 0)
            ], atTime: CHHapticTimeImmediate)
        } catch { recover(error) }
    }

    func stopTurbine() {
        guard spinning else { return }
        spinning = false
        do { try turbine?.stop(atTime: CHHapticTimeImmediate) } catch { recover(error) }
    }
}
