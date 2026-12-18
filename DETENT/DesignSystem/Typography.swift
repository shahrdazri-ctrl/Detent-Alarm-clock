import SwiftUI

enum HardwareType {
    static let lcd = Font.system(size: 68, weight: .semibold, design: .rounded).monospacedDigit()
    static let dock = Font.system(size: 136, weight: .bold, design: .rounded).monospacedDigit()
    static let counter = Font.system(size: 32, weight: .bold, design: .monospaced).monospacedDigit()
    static let label = Font.system(size: 10, weight: .bold, design: .monospaced)
    static let body = Font.system(size: 15, weight: .medium)
}

extension View {
    func etched(_ palette: HardwareThemePalette) -> some View {
        font(HardwareType.label).tracking(1.8).textCase(.uppercase)
            .foregroundStyle(palette.secondaryInk)
    }

    func hardwareShadow(_ palette: HardwareThemePalette) -> some View {
        shadow(color: palette.wheelRimShadow.opacity(0.68), radius: 4, y: 3)
            .shadow(color: palette.wheelRimShadow.opacity(0.38), radius: 14, y: 10)
    }
}

struct DetentMark: View {
    let palette: HardwareThemePalette

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 2) {
                ForEach(0..<4, id: \.self) { index in
                    Capsule().fill(palette.hardwareAccent)
                        .frame(width: 4, height: index == 0 || index == 3 ? 14 : 22)
                }
            }
            .rotationEffect(.degrees(18))
            .accessibilityHidden(true)
            Text("DETENT").font(.system(size: 25, weight: .black)).tracking(-1)
        }
        .foregroundStyle(palette.primaryInk)
    }
}
