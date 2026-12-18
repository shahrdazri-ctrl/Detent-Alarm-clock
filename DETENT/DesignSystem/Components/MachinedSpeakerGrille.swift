import SwiftUI

struct MachinedSpeakerGrille: View {
    var rows = 3
    var cols = 5
    var dotRadius: CGFloat = 1.8
    var body: some View {
        Canvas { context, _ in
            let d = dotRadius * 2
            for row in 0..<rows {
                for col in 0..<cols {
                    let box = CGRect(x: CGFloat(col) * d * 2, y: CGFloat(row) * d * 2, width: d, height: d)
                    context.fill(Path(ellipseIn: box.offsetBy(dx: 0.4, dy: 1)), with: .color(.white.opacity(0.55)))
                    context.fill(Path(ellipseIn: box), with: .linearGradient(
                        Gradient(colors: [.black.opacity(0.9), .black.opacity(0.48)]),
                        startPoint: box.origin, endPoint: CGPoint(x: box.maxX, y: box.maxY)))
                }
            }
        }.frame(width: CGFloat(cols * 4 - 2) * dotRadius + 1, height: CGFloat(rows * 4 - 2) * dotRadius + 1)
            .accessibilityHidden(true)
    }
}
