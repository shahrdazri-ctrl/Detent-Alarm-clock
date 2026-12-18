import SwiftUI

struct BrushedMetalFader: View {
    let palette: HardwareThemePalette
    let title: String
    @Binding var level: Double
    let onDetent: (Int) -> Void

    private func set(_ value: Double) {
        let next = min(1, max(0, value))
        let oldStep = Int((level * 10).rounded())
        let step = Int((next * 10).rounded())
        level = next
        if step != oldStep { onDetent(step) }
    }

    var body: some View {
        VStack {
            Text(title).etched(palette)
            GeometryReader { geo in
                let travel = max(1, geo.size.height - 44)
                ZStack {
                    VStack(spacing: 0) {
                        ForEach(0...10, id: \.self) { index in
                            Rectangle().fill(palette.secondaryInk).frame(width: index % 5 == 0 ? 62 : 46, height: 1)
                            if index < 10 { Spacer(minLength: 0) }
                        }
                    }.frame(height: travel)
                    Capsule().fill(palette.lcdCavity).frame(width: 10)
                        .overlay(Capsule().strokeBorder(LinearGradient(colors: [palette.cavityShadow, palette.cavityHighlight],
                            startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2))
                    RoundedRectangle(cornerRadius: 6).fill(palette.wheelBody.gradient)
                        .frame(width: 56, height: 40)
                        .modifier(HardwareGrainModifier(palette: palette))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.wheelRimLight, lineWidth: 1))
                        .overlay(Rectangle().fill(palette.hardwareAccent).frame(height: 3))
                        .hardwareShadow(palette)
                        .offset(y: (0.5 - CGFloat(level)) * travel)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                        set(1 - Double((drag.location.y - 22) / travel))
                    })
            }
            Text(level, format: .percent.precision(.fractionLength(0))).font(HardwareType.label)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(level.formatted(.percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in set(level + (direction == .increment ? 0.1 : -0.1)) }
    }
}
