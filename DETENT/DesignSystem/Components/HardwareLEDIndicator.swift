import SwiftUI

struct HardwareLEDIndicator: View {
    let isLit: Bool
    let color: Color
    var body: some View {
        Circle().fill(isLit ? color : Color.gray.opacity(0.18))
            .overlay(Circle().strokeBorder(LinearGradient(colors: [.black.opacity(0.65), .white.opacity(0.4)],
                startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
            .overlay(Circle().fill(.white.opacity(isLit ? 0.7 : 0)).frame(width: 2, height: 2).offset(x: -1, y: -1))
            .frame(width: 8, height: 8)
            .shadow(color: isLit ? color : .clear, radius: 4)
            .accessibilityHidden(true)
    }
}
