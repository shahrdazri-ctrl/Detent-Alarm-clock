import Foundation
import CoreHaptics

public enum HapticEventLibrary: Sendable {
    public static func rotaryDetent(velocity: Float, isFine: Bool) throws -> CHHapticPattern {
        let clamped = max(0.0, min(1.0, velocity))
        let intensity: Float = isFine ? 0.30 : (0.42 + clamped * 0.38)
        let sharpness: Float = isFine ? 0.92 : (0.75 + clamped * 0.20)
        let ev = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ],
            relativeTime: 0
        )
        return try CHHapticPattern(events: [ev], parameters: [])
    }

    public static func armSwitchResistance(progress: Float) throws -> CHHapticPattern {
        let ev = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: min(0.85, 0.22 + progress * 0.35)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.35)
            ],
            relativeTime: 0,
            duration: 0.045
        )
        return try CHHapticPattern(events: [ev], parameters: [])
    }

    public static func armSwitchLockClack() throws -> CHHapticPattern {
        let e1 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95)
            ],
            relativeTime: 0.000
        )
        let e2 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.95),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.72)
            ],
            relativeTime: 0.018
        )
        return try CHHapticPattern(events: [e1, e2], parameters: [])
    }

    public static func armSwitchRelease() throws -> CHHapticPattern {
        let e1 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.40),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.75)
            ],
            relativeTime: 0.000
        )
        let e2 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.62),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.45)
            ],
            relativeTime: 0.016
        )
        return try CHHapticPattern(events: [e1, e2], parameters: [])
    }

    public static func safeTumblerPass(nearGate: Bool) throws -> CHHapticPattern {
        let ev = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: nearGate ? 0.68 : 0.48),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: nearGate ? 0.55 : 0.88)
            ],
            relativeTime: 0
        )
        return try CHHapticPattern(events: [ev], parameters: [])
    }

    public static func safeTumblerLockKaChunk() throws -> CHHapticPattern {
        let e1 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.70),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95)
            ],
            relativeTime: 0.000
        )
        let e2 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.00),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.48)
            ],
            relativeTime: 0.025
        )
        let e3 = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.20)
            ],
            relativeTime: 0.055,
            duration: 0.060
        )
        return try CHHapticPattern(events: [e1, e2, e3], parameters: [])
    }

    public static func safeTumblerOvershootReset() throws -> CHHapticPattern {
        let e1 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.75),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.30)
            ],
            relativeTime: 0.000
        )
        let e2 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
            ],
            relativeTime: 0.075
        )
        return try CHHapticPattern(events: [e1, e2], parameters: [])
    }

    public static func breakerSwitchFlip() throws -> CHHapticPattern {
        let e1 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.92),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.82)
            ],
            relativeTime: 0.000
        )
        let e2 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.50)
            ],
            relativeTime: 0.020
        )
        return try CHHapticPattern(events: [e1, e2], parameters: [])
    }

    public static func breakerSpringReject() throws -> CHHapticPattern {
        let events: [CHHapticEvent] = [
            (0.000, Float(0.85)),
            (0.055, Float(0.65)),
            (0.110, Float(0.45))
        ].map { t, intensity in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
                ],
                relativeTime: t
            )
        }
        return try CHHapticPattern(events: events, parameters: [])
    }

    public static func disarmSuccessFanfare() throws -> CHHapticPattern {
        let e1 = CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.80), .init(parameterID: .hapticSharpness, value: 0.85)], relativeTime: 0.00)
        let e2 = CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.90), .init(parameterID: .hapticSharpness, value: 0.90)], relativeTime: 0.08)
        let e3 = CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 1.00), .init(parameterID: .hapticSharpness, value: 0.60)], relativeTime: 0.17)
        let e4 = CHHapticEvent(eventType: .hapticContinuous, parameters: [.init(parameterID: .hapticIntensity, value: 0.40), .init(parameterID: .hapticSharpness, value: 0.30)], relativeTime: 0.20, duration: 0.12)
        return try CHHapticPattern(events: [e1, e2, e3, e4], parameters: [])
    }

    public static func ignitionTurbineContinuous() throws -> CHHapticPattern {
        var events = [CHHapticEvent(eventType: .hapticContinuous, parameters: [
            .init(parameterID: .hapticIntensity, value: 1),
            .init(parameterID: .hapticSharpness, value: 0.5)
        ], relativeTime: 0, duration: 8)]
        for second in 1...7 {
            events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.45),
                .init(parameterID: .hapticSharpness, value: 0.6)
            ], relativeTime: Double(second)))
        }
        return try CHHapticPattern(events: events, parameters: [])
    }
}
