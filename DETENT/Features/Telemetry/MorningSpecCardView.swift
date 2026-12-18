import SwiftUI

struct MorningSpecCardView: View {
    let summary: StreakSummary
    let palette: HardwareThemePalette
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DetentMark(palette: palette)
            Horizon(palette: palette, hour: 7, animated: false).frame(minHeight: 60, maxHeight: 170)
                .background(palette.lcdCavity).clipShape(RoundedRectangle(cornerRadius: 16))
            Spacer(minLength: 0)
            Text("\(summary.currentStreak)").font(HardwareType.lcd).foregroundStyle(palette.hardwareAccent)
            Text("DAY FIRST-RING STREAK").font(.headline.monospaced())
            GridDots(summary: summary, palette: palette)
            Text(String(format: "AVG DISARM · %.1fs", summary.averageDisarmSeconds)).font(.headline.monospaced())
            Text("\(summary.totalCleanWakes) ZERO-SNOOZE WAKES").etched(palette)
            Spacer(minLength: 0)
            Divider()
            Text("DETENT — TACTILE ALARM FOR iOS").font(HardwareType.label)
        }.padding(24).foregroundStyle(palette.primaryInk).background(palette.chassisBase)
    }
}

private struct GridDots: View {
    let summary: StreakSummary
    let palette: HardwareThemePalette
    var body: some View {
        VStack(spacing: 6) {
            ForEach(0..<6, id: \.self) { r in
                HStack(spacing: 8) {
                    ForEach(0..<15, id: \.self) { c in
                        let state = summary.ninetyDayGrid[15 * r + c].state
                        Circle().fill(state == .cleanFirstRing ? palette.hardwareAccent :
                            (state == .snoozedOrOverridden ? palette.dangerRed : palette.cavityShadow.opacity(0.5)))
                    }
                }
            }
        }.frame(height: 100)
    }
}

struct ExportCardButton: View {
    let model: ConsoleViewModel
    var title = "SHARE WAKE HISTORY"
    var emphasized = true
    @State private var choose = false
    @State private var file: URL?
    @State private var failure: String?
    var body: some View {
        IndustrialKeycapButton(palette: model.palette, selected: emphasized, action: { choose = true }) {
            Label(title, systemImage: "square.and.arrow.up")
        }.confirmationDialog("Export format", isPresented: $choose) {
            Button("9:16 STORY") { export(640) }
            Button("4:5 FEED") { export(450) }
        }.sheet(isPresented: Binding(get: { file != nil }, set: { if !$0 { file = nil } })) {
            if let file { ShareSheet(url: file) }
        }
        if let failure { Text(failure).font(.caption) }
    }

    private func export(_ height: CGFloat) {
        let renderer = ImageRenderer(content: MorningSpecCardView(summary: model.streaks, palette: model.palette)
            .frame(width: 360, height: height))
        renderer.scale = 3
        guard let png = renderer.uiImage?.pngData() else { failure = "Unable to render card."; return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("DETENT-\(UUID().uuidString).png")
        do { try png.write(to: url, options: .atomic); file = url }
        catch { failure = error.localizedDescription }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {
        controller.title = "DETENT"
    }
}
