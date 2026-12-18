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

struct KeycapStyle: ButtonStyle {
    let palette: HardwareThemePalette
    var selected = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label.font(.system(size: 12, weight: .bold, design: .monospaced))
            .lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(selected ? Color.black : palette.primaryInk)
            .padding(.horizontal, 4).frame(maxWidth: .infinity, minHeight: 44)
            .background(KeySurface(palette: palette, selected: selected, down: down))
            .scaleEffect(down && !reduced ? 0.97 : 1)
            .offset(y: down && !reduced ? 2 : 0)
            .opacity(down && reduced ? 0.72 : 1)
            .animation(reduced ? nil : (down ? .easeOut(duration: 0.06) :
                .spring(response: 0.24, dampingFraction: 0.68)), value: down)
            .animation(reduced ? nil : .easeOut(duration: 0.18), value: selected)
    }
}

struct KeySurface: View {
    let palette: HardwareThemePalette
    var selected = false
    var down = false
    var radius: CGFloat = 12

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let color = selected ? palette.hardwareAccent : palette.chassisPlate
        let depth: CGFloat = down ? 1 : 3
        ZStack {
            shape.fill(color).overlay(shape.fill(.black.opacity(0.29))).offset(y: depth)
            shape.fill(color)
                .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.19), .clear, .black.opacity(0.08)],
                                                   startPoint: .top, endPoint: .bottom)))
                .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.62), .black.opacity(0.14)],
                                                           startPoint: .top, endPoint: .bottom), lineWidth: 1))
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.22), radius: depth * 0.65, y: depth)
        .shadow(color: .black.opacity(0.12), radius: depth * 1.5, y: depth * 1.5)
    }
}

/// Ribbed thumb piece shared by the alarm switch and the breaker bank.
struct SwitchCap: View {
    let palette: HardwareThemePalette
    let engaged: Bool

    var body: some View {
        VStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { _ in
                Capsule().fill(.black.opacity(0.38)).frame(height: 2)
                    .shadow(color: .white.opacity(0.6), radius: 0.4, y: 1)
            }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KeySurface(palette: palette, selected: engaged, radius: 9))
        .shadow(color: .black.opacity(0.66), radius: 5, y: 6)
    }
}
