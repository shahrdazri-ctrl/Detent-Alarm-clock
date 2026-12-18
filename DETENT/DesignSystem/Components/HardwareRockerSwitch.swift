import SwiftUI

struct HardwareRockerSwitch: View {
    let palette: HardwareThemePalette
    let isArmed: Bool
    let onResistanceDrag: (Float) -> Void
    let onToggleArmed: (Bool) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @GestureState private var translation: CGFloat = 0
    @State private var crossed = false

    private let travel: CGFloat = 62

    private func offset(_ shift: CGFloat) -> CGFloat {
        min(travel / 2, max(-travel / 2, (isArmed ? -travel : travel) / 2 + shift))
    }

    var body: some View {
        let position = offset(translation)
        VStack(spacing: 10) {
            HStack(spacing: 4) {
                HardwareLEDIndicator(isLit: isArmed, color: palette.hardwareAccent)
                Text("ARM")
            }
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(hex: 0x121315).shadow(.inner(color: .black, radius: 5, y: 5)))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(palette.cavityShadow, lineWidth: 1.5))
                Image(systemName: isArmed ? "power" : "chevron.up.2")
                    .font(.system(size: 18, weight: .bold)).foregroundStyle(palette.hardwareAccent)
                    .offset(y: isArmed ? 32 : -32)
                SwitchCap(palette: palette, engaged: isArmed)
                    .frame(width: 46, height: 54)
                    .rotation3DEffect(.degrees(reduced ? 0 : -position * 0.28), axis: (x: 1, y: 0, z: 0))
                    .offset(y: position)
            }
            .frame(width: 56, height: 132)
            .animation(reduced ? nil : .spring(response: 0.3, dampingFraction: 0.72), value: isArmed)
            Text("OFF").foregroundStyle(isArmed ? palette.secondaryInk : palette.primaryInk)
        }
        .frame(width: 64)
        .font(.system(size: 12, weight: .heavy, design: .monospaced))
        .tracking(1.4)
        .contentShape(Rectangle())
        .onTapGesture { onToggleArmed(!isArmed) }
        .gesture(DragGesture(minimumDistance: 5)
            .updating($translation) { value, state, _ in state = value.translation.height }
            .onChanged { value in
                let progress = Float(0.5 - offset(value.translation.height) / travel)
                let over = isArmed ? progress < 0.48 : progress > 0.52
                if over && !crossed { onResistanceDrag(progress) }
                crossed = over
            }
            .onEnded { value in
                crossed = false
                let target = offset(value.translation.height) < 0
                if target != isArmed { onToggleArmed(target) }
            })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Alarm Arming Switch")
        .accessibilityValue(isArmed ? "Armed" : "Off")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onToggleArmed(!isArmed) }
        .accessibilityIdentifier("console_arm_switch")
    }
}
