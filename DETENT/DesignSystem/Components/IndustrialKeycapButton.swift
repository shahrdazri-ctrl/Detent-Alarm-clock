import SwiftUI

struct IndustrialKeycapButton<Label: View>: View {
    let palette: HardwareThemePalette
    var selected = false
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action, label: label)
            .buttonStyle(KeycapStyle(palette: palette, selected: selected))
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct KeycapStyle: ButtonStyle {
    let palette: HardwareThemePalette
    let selected: Bool
    @Environment(\.accessibilityReduceMotion) var reduced
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        let cap = RoundedRectangle(cornerRadius: 9, style: .continuous)
        configuration.label.font(HardwareType.label).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(selected ? Color.black : palette.primaryInk)
            .padding(.horizontal, 4).frame(maxWidth: .infinity, minHeight: 44)
            .background(cap.fill((selected ? palette.hardwareAccent : palette.chassisPlate).gradient))
            .overlay(cap.strokeBorder(LinearGradient(colors: [palette.wheelRimLight, palette.wheelRimShadow],
                startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
            .background(cap.fill(palette.chassisBorder).offset(y: 2))
            .hardwareShadow(palette)
            .scaleEffect(down && !reduced ? 0.965 : 1)
            .offset(y: down && !reduced ? 2 : 0)
            .opacity(down && reduced ? 0.72 : 1)
            .animation(reduced ? .easeInOut(duration: 0.16) : (down ? .easeOut(duration: 0.06) :
                .spring(response: 0.24, dampingFraction: 0.72)), value: down)
    }
}
