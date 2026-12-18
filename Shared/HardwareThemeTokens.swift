import SwiftUI

public struct HardwareThemePalette: Sendable {
    public let theme: HardwareTheme
    public let chassisBase: Color
    public let chassisPlate: Color
    public let chassisBorder: Color
    public let lcdCavity: Color
    public let lcdGhostDigit: Color
    public let lcdPrimaryDigit: Color
    public let lcdSecondaryText: Color
    public let primaryInk: Color
    public let secondaryInk: Color
    public let hardwareAccent: Color
    public let accentSecondary: Color
    public let dangerRed: Color
    public let wheelBody: Color
    public let wheelRimLight: Color
    public let wheelRimShadow: Color
    public let wheelTickMajor: Color
    public let wheelTickMinor: Color
    public let cavityShadow: Color
    public let cavityHighlight: Color
    public let metalGrainIntensity: Float
    public let directionalBrushStrength: Float
    public let hardwareAccentHex: UInt32
    public let preferredColorScheme: ColorScheme

    public static func palette(for theme: HardwareTheme) -> HardwareThemePalette {
        switch theme {
        case .dieterChalk:
            return HardwareThemePalette(
                theme: .dieterChalk,
                chassisBase: Color(hex: 0xD8D6CE),
                chassisPlate: Color(hex: 0xF6F5F1),
                chassisBorder: Color(hex: 0xD6D1C7),
                lcdCavity: Color(hex: 0x121518),
                lcdGhostDigit: Color(hex: 0x27292C),
                lcdPrimaryDigit: Color(hex: 0xF4F2EC),
                lcdSecondaryText: Color(hex: 0xC0C3C4),
                primaryInk: Color(hex: 0x18181A),
                secondaryInk: Color(hex: 0x545451),
                hardwareAccent: Color(hex: 0xFF4F00),
                accentSecondary: Color(hex: 0x1F8A4C),
                dangerRed: Color(hex: 0xD92B2B),
                wheelBody: Color(hex: 0xD6D4CB),
                wheelRimLight: Color.white.opacity(0.78),
                wheelRimShadow: Color(hex: 0x8B867C).opacity(0.42),
                wheelTickMajor: Color(hex: 0x2A2A2D),
                wheelTickMinor: Color(hex: 0x9E9A91),
                cavityShadow: Color(hex: 0xB5B0A6),
                cavityHighlight: Color.white.opacity(0.75),
                metalGrainIntensity: 0.028,
                directionalBrushStrength: 0.0,
                hardwareAccentHex: 0xFF4F00,
                preferredColorScheme: .light
            )

        case .matteGraphite:
            return HardwareThemePalette(
                theme: .matteGraphite,
                chassisBase: Color(hex: 0x161719),
                chassisPlate: Color(hex: 0x2D3138),
                chassisBorder: Color(hex: 0x2E3138),
                lcdCavity: Color(hex: 0x0B0C0E),
                lcdGhostDigit: Color(hex: 0x17191D),
                lcdPrimaryDigit: Color(hex: 0xF5F6F8),
                lcdSecondaryText: Color(hex: 0x8A909B),
                primaryInk: Color(hex: 0xF0F2F5),
                secondaryInk: Color(hex: 0xAEB5C2),
                hardwareAccent: Color(hex: 0xF5C400),
                accentSecondary: Color(hex: 0x2EC27E),
                dangerRed: Color(hex: 0xFF453A),
                wheelBody: Color(hex: 0x363B44),
                wheelRimLight: Color(hex: 0x484D58).opacity(0.65),
                wheelRimShadow: Color.black.opacity(0.85),
                wheelTickMajor: Color(hex: 0xD8DCE3),
                wheelTickMinor: Color(hex: 0x555B66),
                cavityShadow: Color(hex: 0x07080A),
                cavityHighlight: Color(hex: 0x323640).opacity(0.55),
                metalGrainIntensity: 0.036,
                directionalBrushStrength: 0.15,
                hardwareAccentHex: 0xF5C400,
                preferredColorScheme: .dark
            )

        case .fieldAmber:
            return HardwareThemePalette(
                theme: .fieldAmber,
                chassisBase: Color(hex: 0x000000),
                chassisPlate: Color(hex: 0x15120E),
                chassisBorder: Color(hex: 0x24190C),
                lcdCavity: Color(hex: 0x050300),
                lcdGhostDigit: Color(hex: 0x1C1104),
                lcdPrimaryDigit: Color(hex: 0xFF8C1A),
                lcdSecondaryText: Color(hex: 0xCC6A0D),
                primaryInk: Color(hex: 0xFF9A33),
                secondaryInk: Color(hex: 0xD48946),
                hardwareAccent: Color(hex: 0xFF7A00),
                accentSecondary: Color(hex: 0xFFB347),
                dangerRed: Color(hex: 0xFF3B30),
                wheelBody: Color(hex: 0x302619),
                wheelRimLight: Color(hex: 0x3D2912).opacity(0.70),
                wheelRimShadow: Color.black.opacity(0.95),
                wheelTickMajor: Color(hex: 0xFF8C1A),
                wheelTickMinor: Color(hex: 0x66390B),
                cavityShadow: Color.black,
                cavityHighlight: Color(hex: 0x2B1B0A).opacity(0.60),
                metalGrainIntensity: 0.008,
                directionalBrushStrength: 0.0,
                hardwareAccentHex: 0xFF7A00,
                preferredColorScheme: .dark
            )

        case .op1Silver:
            return HardwareThemePalette(
                theme: .op1Silver,
                chassisBase: Color(hex: 0xBBC5CF),
                chassisPlate: Color(hex: 0xE4EBF2),
                chassisBorder: Color(hex: 0xC2C7CE),
                lcdCavity: Color(hex: 0x14181D),
                lcdGhostDigit: Color(hex: 0x202730),
                lcdPrimaryDigit: Color(hex: 0xF2F6FA),
                lcdSecondaryText: Color(hex: 0x74A8D8),
                primaryInk: Color(hex: 0x15181C),
                secondaryInk: Color(hex: 0x4A525F),
                hardwareAccent: Color(hex: 0xFF5034),
                accentSecondary: Color(hex: 0x2D89E5),
                dangerRed: Color(hex: 0xE03131),
                wheelBody: Color(hex: 0xC3CCD8),
                wheelRimLight: Color.white.opacity(0.85),
                wheelRimShadow: Color(hex: 0x7A828E).opacity(0.45),
                wheelTickMajor: Color(hex: 0x1C2026),
                wheelTickMinor: Color(hex: 0x8C939E),
                cavityShadow: Color(hex: 0xA4ACB6),
                cavityHighlight: Color.white.opacity(0.80),
                metalGrainIntensity: 0.042,
                directionalBrushStrength: 0.72,
                hardwareAccentHex: 0xFF5034,
                preferredColorScheme: .light
            )
        }
    }
}

public extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
