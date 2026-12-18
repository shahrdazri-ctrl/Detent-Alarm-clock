import SwiftUI

@MainActor struct ProPreviewBanner: View {
    let theme: HardwareTheme
    let unlock: () -> Void
    let reset: () -> Void
    var body: some View {
        let p = HardwareThemePalette.palette(for: theme)
        HStack {
            Text(theme.displayName)
            Spacer()
            Button("UNLOCK PRO", action: unlock).foregroundStyle(p.hardwareAccent)
            Button("RESET", action: reset)
        }.lineLimit(1).minimumScaleFactor(0.75).font(HardwareType.label).foregroundStyle(p.lcdPrimaryDigit)
            .padding(.horizontal, 14).frame(height: 44).background(p.lcdCavity, in: Capsule())
    }
}
