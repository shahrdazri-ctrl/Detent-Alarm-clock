import SwiftUI

public struct KnurledRotaryWheel: View {
    public let palette: HardwareThemePalette
    public let diameter: CGFloat
    public let isFineMode: Bool
    public let onToggleFineMode: () -> Void
    public let onStepDelta: (_ deltaMinutes: Int, _ velocity: Float) -> Void

    @State private var tracker = RotaryWheelTracker()
    @State private var rotationRadians: Double = 0.0
    @State private var committedAngle: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        palette: HardwareThemePalette,
        diameter: CGFloat = 236,
        isFineMode: Bool,
        onToggleFineMode: @escaping () -> Void,
        onStepDelta: @escaping (_ deltaMinutes: Int, _ velocity: Float) -> Void
    ) {
        self.palette = palette
        self.diameter = diameter
        self.isFineMode = isFineMode
        self.onToggleFineMode = onToggleFineMode
        self.onStepDelta = onStepDelta
    }

    public var body: some View {
        let outerChannel = diameter + 14
        let centerPoint = CGPoint(x: outerChannel / 2, y: outerChannel / 2)

        let hub = outerChannel * 0.408
        ZStack {
            MachinedDial(palette: palette, diameter: outerChannel, radians: rotationRadians,
                         graduations: isFineMode ? 60 : 96)
                .shadow(color: palette.wheelRimShadow.opacity(0.65), radius: 9, y: 7)
                .onLongPressGesture(minimumDuration: 0.45, perform: onToggleFineMode)
            Button(action: onToggleFineMode) {
                VStack(spacing: 2) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: hub * 0.18, weight: .bold))
                        .rotationEffect(.degrees(isFineMode && !reduceMotion ? 180 : 0))
                        .foregroundStyle(palette.hardwareAccent)
                    Text(isFineMode ? "1 MIN" : "5 MIN")
                        .font(.system(size: hub * 0.18, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                    Text(isFineMode ? "FINE" : "STEP")
                        .font(.system(size: hub * 0.108, weight: .bold, design: .monospaced))
                        .tracking(1.8).foregroundStyle(.white.opacity(0.72))
                }
                .frame(width: hub, height: hub)
                .background(DialHub())
                .contentShape(Circle())
                .animation(reduceMotion ? nil : .spring(duration: 0.32), value: isFineMode)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFineMode ? "One minute steps" : "Five minute steps")
            .accessibilityHint("Switch between one and five minute steps")
            .accessibilityIdentifier("console_wheel_fine_toggle")
        }
        .frame(width: outerChannel, height: outerChannel)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    let res = tracker.updateDrag(point: value.location, center: centerPoint, isFineMode: isFineMode)
                    rotationRadians += res.visualAngleDeltaRadians
                    if res.minuteStepsDelta != 0 {
                        committedAngle += Double(res.minuteStepsDelta) * 2 * .pi / (isFineMode ? 60 : 24)
                        let multiplier = isFineMode ? 1 : 5
                        onStepDelta(res.minuteStepsDelta * multiplier, res.normalizedVelocity)
                    }
                }
                .onEnded { _ in
                    tracker.reset()
                    let snapped = committedAngle
                    if reduceMotion {
                        rotationRadians = snapped
                    } else {
                        withAnimation(.interpolatingSpring(mass: 0.75, stiffness: 320, damping: 26)) {
                            rotationRadians = snapped
                        }
                    }
                }
        )
        .onChange(of: isFineMode) { _, _ in
            tracker.reset()
            rotationRadians = 0
            committedAngle = 0
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Alarm Time Rotary Dial")
        .accessibilityIdentifier("console_rotary_wheel")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onStepDelta(isFineMode ? 1 : 5, 0.5)
            case .decrement: onStepDelta(isFineMode ? -1 : -5, 0.5)
            @unknown default: break
            }
        }
    }
}
