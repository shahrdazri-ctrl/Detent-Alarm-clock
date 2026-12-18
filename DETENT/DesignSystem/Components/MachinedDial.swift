import SwiftUI

/// Shared rotary assembly for time setting, Safe-Cracker and the finish samples.
struct MachinedDial: View {
    let palette: HardwareThemePalette
    let diameter: CGFloat
    let radians: Double
    var graduations = 96
    var showsIndex = true

    var body: some View {
        let rotor = diameter * 0.835
        ZStack {
            Circle().fill(LinearGradient(colors: [palette.cavityShadow, palette.cavityHighlight],
                                         startPoint: .top, endPoint: .bottom))
            Circle().fill(Color(hex: 0x101114).shadow(.inner(color: .black, radius: 4, y: 3)))
                .padding(diameter * 0.012)
            scale
            Circle()
                .fill(palette.wheelBody)
                .modifier(WheelSheen(diameter: rotor, rotation: radians))
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(LinearGradient(colors: [palette.wheelRimLight, .black.opacity(0.7)],
                    startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
                .frame(width: rotor, height: rotor)
                .shadow(color: .black.opacity(0.94), radius: diameter * 0.017, y: diameter * 0.018)
            if showsIndex {
                Capsule()
                    .fill(palette.hardwareAccent)
                    .frame(width: rotor * 0.038, height: rotor * 0.115)
                    .overlay(Capsule().strokeBorder(.black.opacity(0.24), lineWidth: 1))
                    .shadow(color: palette.hardwareAccent.opacity(0.75), radius: 4)
                    .offset(y: -rotor * 0.354)
                    .rotationEffect(.radians(radians))
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }

    private var scale: some View {
        Canvas { context, size in
            let radius = size.width / 2
            context.translateBy(x: radius, y: radius)
            for index in 0..<graduations {
                let major = index % (graduations == 96 ? 4 : 5) == 0
                let width = diameter * (major ? 0.008 : 0.004)
                let mark = CGRect(x: -width / 2, y: -radius * 0.947, width: width,
                                  height: radius * (major ? 0.083 : 0.042))
                let color = index == 0 ? palette.hardwareAccent : Color.white.opacity(major ? 0.95 : 0.46)
                context.fill(Path(roundedRect: mark, cornerRadius: width / 2), with: .color(color))
                context.rotate(by: .degrees(360 / Double(graduations)))
            }
        }
    }
}

struct DialHub: View {
    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [.black.opacity(0.8), .white.opacity(0.52)],
                                        startPoint: .top, endPoint: .bottom))
            Circle().fill(LinearGradient(colors: [Color(hex: 0x3C3E41), Color(hex: 0x141619)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Circle().strokeBorder(.white.opacity(0.19), lineWidth: 1))
                .shadow(color: .black.opacity(0.7), radius: 2, y: 2).padding(3)
        }
    }
}
