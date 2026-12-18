import SwiftUI

public struct HardwareRockerSwitch: View {
    public let palette: HardwareThemePalette
    public let isArmed: Bool
    public let onResistanceDrag: (Float) -> Void
    public let onToggleArmed: (Bool) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragOffsetY: CGFloat = 0
    @State private var crossedResistanceZone: Bool = false

    private let trackHeight: CGFloat = 112
    private let capHeight: CGFloat = 56
    private var maxTravel: CGFloat { trackHeight - capHeight - 8 }

    public init(
        palette: HardwareThemePalette,
        isArmed: Bool,
        onResistanceDrag: @escaping (Float) -> Void,
        onToggleArmed: @escaping (Bool) -> Void
    ) {
        self.palette = palette
        self.isArmed = isArmed
        self.onResistanceDrag = onResistanceDrag
        self.onToggleArmed = onToggleArmed
    }

    public var body: some View {
        let baseOffset: CGFloat = isArmed ? -(maxTravel / 2) : (maxTravel / 2)
        let currentOffset = min(maxTravel / 2, max(-(maxTravel / 2), baseOffset + dragOffsetY))

        VStack(spacing: 8) {
            HStack(spacing: 4) {
                Circle()
                    .fill(isArmed ? palette.hardwareAccent : palette.cavityShadow.opacity(0.6))
                    .frame(width: 7, height: 7)
                    .shadow(color: isArmed ? palette.hardwareAccent.opacity(0.9) : .clear, radius: 5)
                Text("ARM")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .kerning(1.5)
                    .foregroundStyle(isArmed ? palette.primaryInk : palette.secondaryInk)
            }

            ZStack {
                // Recessed vertical aluminum switch channel
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(palette.lcdCavity)
                    .frame(width: 52, height: trackHeight)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [palette.cavityShadow, palette.cavityHighlight],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    )

                // Raised physical Braun orange thumb rocker cap with 4 grip ribs
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isArmed ? palette.hardwareAccent : palette.wheelBody)
                    .frame(width: 44, height: capHeight)
                    .overlay(
                        VStack(spacing: 5) {
                            ForEach(0..<4, id: \.self) { _ in
                                Capsule()
                                    .fill((isArmed ? Color.black : palette.primaryInk).opacity(0.24))
                                    .frame(width: 24, height: 2)
                            }
                        }
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.55), Color.black.opacity(0.35)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1.2
                            )
                    )
                    .shadow(color: Color.black.opacity(0.45), radius: 5, x: 0, y: isArmed ? 4 : -2)
                    .offset(y: currentOffset)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(reduceMotion ? .easeInOut(duration: 0.16) : .interpolatingSpring(mass: 0.65, stiffness: 420, damping: 24)) {
                    onToggleArmed(!isArmed)
                }
            }
            .gesture(
                DragGesture(minimumDistance: 4)
                    .onChanged { value in
                        dragOffsetY = value.translation.height
                        let normalized = Float((maxTravel / 2 - currentOffset) / max(1, maxTravel))
                        if (isArmed ? normalized <= 0.48 : normalized >= 0.52) && !crossedResistanceZone {
                            crossedResistanceZone = true
                            onResistanceDrag(normalized)
                        }
                    }
                    .onEnded { _ in
                        let shouldArm = isArmed ? currentOffset < maxTravel * 0.02 : currentOffset <= -maxTravel * 0.02
                        dragOffsetY = 0
                        crossedResistanceZone = false
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.16) : .interpolatingSpring(mass: 0.65, stiffness: 420, damping: 24)) {
                            if shouldArm != isArmed {
                                onToggleArmed(shouldArm)
                            }
                        }
                    }
            )

            Text("OFF")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .kerning(1.5)
                .foregroundStyle(!isArmed ? palette.primaryInk : palette.secondaryInk)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(palette.chassisPlate)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(palette.chassisBorder, lineWidth: 1.2)
                )
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Alarm Arming Switch")
        .accessibilityValue(isArmed ? "Armed" : "Off")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onToggleArmed(!isArmed) }
        .accessibilityIdentifier("console_arm_switch")
    }
}
