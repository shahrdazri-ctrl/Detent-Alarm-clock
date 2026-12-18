import Foundation
import CoreGraphics

public struct RotaryWheelStepResult: Sendable, Equatable {
    public let visualAngleDeltaRadians: Double
    public let minuteStepsDelta: Int         // e.g., +1 means +5m (or +1m in fine mode)
    public let normalizedVelocity: Float     // 0.0...1.0 for CoreHaptics intensity scaling
}

public struct RotaryWheelTracker: Sendable {
    private var lastAngle: Double?
    private var accumulatedRadians: Double = 0.0

    public init() {}

    public mutating func reset() {
        lastAngle = nil
        accumulatedRadians = 0.0
    }

    public mutating func updateDrag(
        point: CGPoint,
        center: CGPoint,
        isFineMode: Bool
    ) -> RotaryWheelStepResult {
        let dx = Double(point.x - center.x)
        let dy = Double(point.y - center.y)
        // Deadzone right at center hub (<18pt radius) avoids wild atan2 flips
        if hypot(dx, dy) < 18.0 {
            return RotaryWheelStepResult(visualAngleDeltaRadians: 0, minuteStepsDelta: 0, normalizedVelocity: 0)
        }

        let angle = atan2(dy, dx)
        guard let previous = lastAngle else {
            lastAngle = angle
            return RotaryWheelStepResult(visualAngleDeltaRadians: 0, minuteStepsDelta: 0, normalizedVelocity: 0)
        }
        lastAngle = angle

        var delta = angle - previous
        if delta > .pi { delta -= 2.0 * .pi }
        else if delta < -.pi { delta += 2.0 * .pi }

        if abs(delta) < 0.0005 {
            return RotaryWheelStepResult(visualAngleDeltaRadians: 0, minuteStepsDelta: 0, normalizedVelocity: 0)
        }
        delta = max(-0.8, min(0.8, delta))
        accumulatedRadians += delta

        let radiansPerStep = isFineMode ? ((2.0 * .pi) / 60.0) : ((2.0 * .pi) / 24.0)
        var steps = 0
        while abs(accumulatedRadians) >= radiansPerStep {
            let dir = accumulatedRadians > 0 ? 1 : -1
            accumulatedRadians -= Double(dir) * radiansPerStep
            steps += dir
        }

        let velocity = min(1.0, Float(abs(delta) / 0.18))
        return RotaryWheelStepResult(
            visualAngleDeltaRadians: delta,
            minuteStepsDelta: steps,
            normalizedVelocity: velocity
        )
    }

    public static func applyMinuteDelta(hour: Int, minute: Int, deltaMinutes: Int) -> (hour: Int, minute: Int) {
        let currentTotal = (hour * 60 + minute)
        let wrapped = ((currentTotal + deltaMinutes) % 1440 + 1440) % 1440
        return (wrapped / 60, wrapped % 60)
    }
}
