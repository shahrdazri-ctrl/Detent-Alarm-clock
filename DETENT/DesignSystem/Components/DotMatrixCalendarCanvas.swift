import SwiftUI

struct DotMatrixCalendarCanvas: View {
    let palette: HardwareThemePalette
    let cells: [DotMatrixCell]
    let detail: (String) -> String
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var selection: Int?

    var body: some View {
        VStack(alignment: .leading) {
            TimelineView(.animation(minimumInterval: 1 / 20, paused: reduced || cells.last?.state != .todayPending)) { time in
                Canvas { context, size in
                    let dx = size.width / 15
                    let dy = size.height / 6
                    let radius = min(dx, dy) * 0.31
                    for (i, cell) in cells.prefix(90).enumerated() {
                        let x = (CGFloat(i % 15) + 0.5) * dx
                        let y = (CGFloat(i / 15) + 0.5) * dy
                        let box = CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)
                        let dot = Path(ellipseIn: box)
                        context.fill(dot, with: .color(palette.cavityShadow.opacity(0.35)))
                        switch cell.state {
                        case .cleanFirstRing:
                            context.drawLayer { glow in
                                glow.addFilter(.shadow(color: palette.hardwareAccent.opacity(0.6), radius: 3))
                                glow.fill(dot, with: .color(palette.hardwareAccent))
                            }
                        case .snoozedOrOverridden:
                            context.stroke(dot, with: .color(palette.dangerRed), lineWidth: 2)
                        case .todayPending:
                            let alpha = reduced ? 0.8 : 0.65 + 0.3 * sin(time.date.timeIntervalSinceReferenceDate * 3)
                            context.stroke(dot, with: .color(palette.primaryInk.opacity(alpha)), lineWidth: 1.5)
                        case .noAlarm: break
                        }
                        if selection == i {
                            context.stroke(Path(ellipseIn: box.insetBy(dx: -2, dy: -2)), with: .color(palette.primaryInk))
                        }
                    }
                }
            }
            .aspectRatio(2.5, contentMode: .fit)
            .overlay {
                GeometryReader { geo in
                    Color.clear.contentShape(Rectangle()).onTapGesture { point in
                        let index = Int(point.y * 6 / geo.size.height) * 15 + Int(point.x * 15 / geo.size.width)
                        if cells.indices.contains(index) { selection = index }
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Wake history")
            .accessibilityValue(cells.isEmpty ? "Empty" : detail(cells[min(selection ?? cells.count - 1, cells.count - 1)].dayKey))
            .accessibilityAdjustableAction { direction in
                guard !cells.isEmpty else { return }
                let i = selection ?? cells.count - 1
                selection = min(cells.count - 1, max(0, i + (direction == .increment ? 1 : -1)))
            }
            if let selection, cells.indices.contains(selection) {
                Text(detail(cells[selection].dayKey)).font(HardwareType.label).foregroundStyle(palette.primaryInk)
            }
        }
    }
}
