import SwiftUI

/// Seven individually cut segments in a 40 × 70 design grid.
struct SegmentDigit: View {
    let number: Int
    let ink: Color
    private static let masks = [0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f]

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 40, y: size.height / 70)
            let mask = Self.masks[number]
            func segment(_ bit: Int, _ x: CGFloat, _ y: CGFloat, vertical: Bool = false) {
                let length: CGFloat = vertical ? 29 : 30
                var bar = Path()
                bar.addLines([
                    CGPoint(x: 0, y: 0), CGPoint(x: 4, y: -4),
                    CGPoint(x: length - 4, y: -4), CGPoint(x: length, y: 0),
                    CGPoint(x: length - 4, y: 4), CGPoint(x: 4, y: 4)
                ])
                bar.closeSubpath()
                var local = context
                local.translateBy(x: x, y: y)
                if vertical { local.rotate(by: .degrees(90)) }
                local.fill(bar, with: .color(ink.opacity(mask & (1 << bit) == 0 ? 0.065 : 1)))
            }
            segment(0, 5, 4)
            segment(1, 36, 5, vertical: true)
            segment(2, 36, 36, vertical: true)
            segment(3, 5, 66)
            segment(4, 4, 36, vertical: true)
            segment(5, 4, 5, vertical: true)
            segment(6, 5, 35)
        }
        .aspectRatio(4.0 / 7, contentMode: .fit)
    }
}

struct SegmentClock: View {
    let hour: Int
    let minute: Int
    let use24HourClock: Bool
    let ink: Color
    let accent: Color
    var colonOpacity = 1.0
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let h = use24HourClock ? hour : (hour + 11) % 12 + 1
        GeometryReader { geo in
            let unit = min(geo.size.height / 70, geo.size.width / (use24HourClock ? 199 : 229))
            HStack(spacing: 6 * unit) {
                digit(h / 10)
                digit(h % 10)
                VStack(spacing: unit * 19) {
                    Circle().frame(width: 8 * unit, height: 8 * unit)
                    Circle().frame(width: 8 * unit, height: 8 * unit)
                }.foregroundStyle(accent).frame(width: 15 * unit).opacity(colonOpacity)
                digit(minute / 10)
                digit(minute % 10)
                if !use24HourClock {
                    Text(hour < 12 ? "AM" : "PM")
                        .font(.system(size: unit * 15, weight: .heavy, design: .monospaced))
                        .foregroundStyle(accent).frame(width: 24 * unit, height: 70 * unit, alignment: .top)
                }
            }
            .frame(height: unit * 70)
            .shadow(color: ink.opacity(0.24), radius: 5 * unit)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio((use24HourClock ? 199.0 : 229.0) / 70, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AlarmReadout.time(hour: hour, minute: minute, use24HourClock: use24HourClock))
    }

    private func digit(_ value: Int) -> some View {
        ZStack {
            SegmentDigit(number: value, ink: ink)
                .id(value)
                .transition(.opacity)
        }
        .animation(reduced ? nil : .easeOut(duration: 0.12), value: value)
    }
}

enum AlarmReadout {
    static func time(hour: Int, minute: Int, use24HourClock: Bool) -> String {
        let h = use24HourClock ? hour : (hour + 11) % 12 + 1
        let period = use24HourClock ? "" : (hour < 12 ? " AM" : " PM")
        return String(format: "%02d:%02d", h, minute) + period
    }
}
