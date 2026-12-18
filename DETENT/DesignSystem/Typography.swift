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
            .foregroundStyle(palette.primaryInk.opacity(0.62))
    }

    func hardwareShadow(_ palette: HardwareThemePalette) -> some View {
        shadow(color: palette.wheelRimShadow.opacity(0.68), radius: 4, y: 3)
            .shadow(color: palette.wheelRimShadow.opacity(0.38), radius: 14, y: 10)
    }
}
