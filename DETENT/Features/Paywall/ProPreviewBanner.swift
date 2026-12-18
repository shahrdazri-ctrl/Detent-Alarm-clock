import SwiftUI

@MainActor struct ProPreviewBanner: View {
    let theme: HardwareTheme
    let unlock: () -> Void
    let reset: () -> Void
    var body: some View {
        let p = HardwareThemePalette.palette(for: theme)
        HStack {
            Text("PREVIEWING " + theme.displayName)
            Spacer()
            Button("UNLOCK PRO", action: unlock).foregroundStyle(p.hardwareAccent)
            Button("RESET", action: reset)
        }.font(HardwareType.label).foregroundStyle(p.lcdPrimaryDigit)
            .padding().background(p.lcdCavity, in: Capsule()).padding(.horizontal)
    }
}
