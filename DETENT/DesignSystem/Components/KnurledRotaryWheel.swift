import SwiftUI

public struct KnurledRotaryWheel: View {
    public let palette: HardwareThemePalette
    public let diameter: CGFloat
    public let isFineMode: Bool
    public let onToggleFineMode: () -> Void
    public let onStepDelta: (_ deltaMinutes: Int, _ velocity: Float) -> Void

    @State private var tracker = RotaryWheelTracker()
    @State private var rotationRadians: Double = 0.0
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

        ZStack {
            // 1. Machined recessed chassis well
            Circle()
                .fill(palette.cavityShadow.opacity(0.45))
                .frame(width: outerChannel, height: outerChannel)
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [palette.cavityShadow, palette.cavityHighlight],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                )

            // 2. Raised physical knurled wheel with 60 precision flutes & Metal brushed sheen
            Canvas { context, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let r = min(size.width, size.height) / 2

                // Base aluminum wheel plate
                let bodyPath = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
                context.fill(bodyPath, with: .color(palette.wheelBody))

                // 60 precision radial knurling & graduation marks rotated by current angle
                for i in 0..<60 {
                    let angle = (Double(i) / 60.0) * 2.0 * .pi + rotationRadians - (.pi / 2.0)
                    let isMajor = (i % 5 == 0)
                    let outerR = r - 4
                    let innerR = r - (isMajor ? 16 : 10)
                    var tick = Path()
                    tick.move(to: CGPoint(x: c.x + CGFloat(cos(angle)) * innerR, y: c.y + CGFloat(sin(angle)) * innerR))
                    tick.addLine(to: CGPoint(x: c.x + CGFloat(cos(angle)) * outerR, y: c.y + CGFloat(sin(angle)) * outerR))
                    context.stroke(
                        tick,
                        with: .color(isMajor ? palette.wheelTickMajor : palette.wheelTickMinor),
                        style: StrokeStyle(lineWidth: isMajor ? 2.2 : 1.1, lineCap: .round)
                    )
                }

                // Signature Braun machined accent pointer notch at angle 0 (12 o'clock + rotation)
                let ptrAngle = rotationRadians - (.pi / 2.0)
                let pStartR = r - 24
                let pEndR = r - 43
                var pointer = Path()
                pointer.move(to: CGPoint(x: c.x + CGFloat(cos(ptrAngle)) * pStartR, y: c.y + CGFloat(sin(ptrAngle)) * pStartR))
                pointer.addLine(to: CGPoint(x: c.x + CGFloat(cos(ptrAngle)) * pEndR, y: c.y + CGFloat(sin(ptrAngle)) * pEndR))
                context.stroke(
                    pointer,
                    with: .color(palette.hardwareAccent),
                    style: StrokeStyle(lineWidth: 5.0, lineCap: .round)
                )

                // Concave thumb dimple opposite pointer (180 degrees) for physical grip reference
                let dimpleAngle = ptrAngle + (.pi * 0.72)
                let dimpleCenter = CGPoint(
                    x: c.x + CGFloat(cos(dimpleAngle)) * (r * 0.64),
                    y: c.y + CGFloat(sin(dimpleAngle)) * (r * 0.64)
                )
                let dimpleRect = CGRect(x: dimpleCenter.x - 16, y: dimpleCenter.y - 16, width: 32, height: 32)
                context.fill(Path(ellipseIn: dimpleRect), with: .color(palette.cavityShadow.opacity(0.35)))
                context.stroke(Path(ellipseIn: dimpleRect), with: .color(palette.wheelRimLight.opacity(0.5)), lineWidth: 1)
            }
            .frame(width: diameter, height: diameter)
            .onLongPressGesture(minimumDuration: 0.45, perform: onToggleFineMode)
            .modifier(WheelSheen(diameter: diameter, rotation: rotationRadians))
            .clipShape(Circle())
            .overlay(
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [palette.wheelRimLight, palette.wheelRimShadow],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 2
                    )
            )
            .hardwareShadow(palette)

            // 3. Center Precision Cap (tap/hold to toggle 5M vs 1M FINE mode)
            Button(action: onToggleFineMode) {
                VStack(spacing: 2) {
                    Circle()
                        .fill(isFineMode ? palette.hardwareAccent : palette.cavityShadow)
                        .frame(width: 6, height: 6)
                        .shadow(color: isFineMode ? palette.hardwareAccent.opacity(0.8) : .clear, radius: 4)
                    Text(isFineMode ? "1M FINE" : "5M STEP")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .kerning(1.2)
                        .foregroundStyle(isFineMode ? palette.hardwareAccent : palette.secondaryInk)
                }
                .frame(width: 76, height: 76)
                .background(
                    Circle()
                        .fill(palette.chassisPlate)
                        .overlay(
                            Circle()
                                .strokeBorder(palette.chassisBorder, lineWidth: 1.5)
                        )
                        .shadow(color: palette.wheelRimShadow.opacity(0.5), radius: 3, x: 0, y: 2)
                )
            }
            .buttonStyle(.plain)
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
                        let multiplier = isFineMode ? 1 : 5
                        onStepDelta(res.minuteStepsDelta * multiplier, res.normalizedVelocity)
                    }
                }
                .onEnded { _ in
                    tracker.reset()
                    let snapStep: Double = 2 * .pi / (isFineMode ? 60 : 24)
                    let snapped = (rotationRadians / snapStep).rounded() * snapStep
                    if reduceMotion {
                        rotationRadians = snapped
                    } else {
                        withAnimation(.interpolatingSpring(mass: 0.75, stiffness: 320, damping: 26)) {
                            rotationRadians = snapped
                        }
                    }
                }
        )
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
