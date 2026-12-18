import SwiftUI

/// A small landscape inside the glass. The alarm time sets the light, while
/// the animation clock moves only the reflections on the water.
struct Horizon: View {
    let palette: HardwareThemePalette
    let hour: Int
    var minute = 0
    var animated = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    private var night: Bool { hour >= 20 || hour < 5 }

    var body: some View {
        let paused = reduced || !animated || phase != .active
        TimelineView(.animation(minimumInterval: 1.0 / 12, paused: paused)) { tick in
            let t = paused ? 0 : tick.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                draw(in: &context, size: size, time: t)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(in ctx: inout GraphicsContext, size: CGSize, time: Double) {
        let w = size.width, h = size.height
        let y = h * 0.73
        let radius = min(w * 0.21, h * 0.242)
        let hours = Double(hour) + Double(minute) / 60
        let elevation = max(0, sin((hours - 5) * .pi / 15))
        let discY = night ? h * 0.35 : h * (0.53 - 0.21 * elevation)
        let disc = CGPoint(x: w * 0.56, y: discY)
        let amber = palette.theme == .fieldAmber
        let cool = (night && !amber) || (palette.theme == .op1Silver && hours < 17)
        let glow = cool ? Color(hex: 0x47BCFF) : palette.hardwareAccent
        let light = cool ? Color(hex: 0xCAF5FF) : Color(hex: 0xFFF2B8)
        let mid = cool ? Color(hex: 0x237CDB) : Color(hex: 0xFF972E)
        let shadow = palette.lcdCavity
        let bounds = Path(CGRect(origin: .zero, size: size))
        ctx.fill(bounds, with: .radialGradient(Gradient(colors: [
            glow.opacity(0.96), glow.opacity(0.48), glow.opacity(0.13), .clear
        ]), center: disc, startRadius: 0, endRadius: radius * 3.25))

        for i in 1...32 {
            let x = CGFloat((i * 73) % 101) * w / 101
            let top = CGFloat((i * i * 13) % 51) * h / 100
            let r: CGFloat = i % 6 == 0 ? 1.6 : 0.85
            let a = (night ? 0.8 : 0.4) + 0.16 * sin(time + Double(i))
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: top, width: r, height: r)), with: .color(light.opacity(a)))
        }

        let face = CGRect(x: disc.x - radius, y: discY - radius, width: radius * 2, height: radius * 2)
        var sun = ctx
        if night {
            var crescent = Path()
            crescent.addRect(face)
            crescent.addEllipse(in: face.offsetBy(dx: radius * 0.52, dy: -radius * 0.32))
            sun.clip(to: crescent, style: FillStyle(eoFill: true))
        }
        sun.fill(Path(ellipseIn: face), with: .linearGradient(Gradient(colors: [light, night ? glow : mid, glow]),
            startPoint: CGPoint(x: disc.x, y: face.minY), endPoint: CGPoint(x: disc.x, y: face.maxY)))

        // Angular ridges at different depths leave a narrow valley for the sun.
        let ridges: [[CGFloat]] = [
            [0.43,0.48,0.42,0.5,0.51,0.58,0.56,0.63,0.58,0.52,0.54,0.48,0.4,0.44,0.35],
            [0.49,0.52,0.53,0.61,0.59,0.64,0.68,0.65,0.66,0.6,0.61,0.55,0.57,0.48,0.46],
            [0.52,0.56,0.63,0.64,0.68,0.69,0.73,0.73,0.73,0.7,0.67,0.65,0.62,0.64,0.57]
        ]
        for (depth, heights) in ridges.enumerated() {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: y))
            for (i, height) in heights.enumerated() {
                path.addLine(to: CGPoint(x: w * CGFloat(i) / CGFloat(heights.count - 1), y: height * h))
            }
            path.addLine(to: CGPoint(x: w, y: y))
            path.closeSubpath()
            ctx.fill(path, with: .color(shadow.opacity(0.56 + 0.21 * Double(depth))))
            ctx.stroke(path, with: .color(glow.opacity(0.5)), lineWidth: 0.65)
        }

        for i in 0..<20 {
            let f = CGFloat(i) / 20
            let dx = sin(time * 1.4 + Double(i) * 13.4) * radius * 0.16
            let half = radius * (0.1 + CGFloat((i * 5) % 9) / 12) * (1 - f * 0.7)
            let line = CGRect(x: disc.x + dx - half, y: y + f * h * 0.26, width: half * 2, height: 0.9)
            ctx.fill(Path(line), with: .color((i % 4 == 0 ? light : glow).opacity(0.93 * (1 - f))))
        }
    }
}
