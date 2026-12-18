import SwiftUI

struct TelemetryView: View {
    let model: ConsoleViewModel
    var body: some View {
        let data = TelemetryViewModel(model)
        let s = data.summary
        let p = model.palette
        VStack(spacing: 12) {
            HStack {
                Text("MORNING TELEMETRY").etched(p)
                Spacer()
                Button("Done") { model.router.panel = nil }
            }
            ScrollView {
                VStack(spacing: 18) {
                    HStack {
                        Text("\(s.currentStreak)").font(.system(size: 56, weight: .bold, design: .rounded))
                        VStack(alignment: .leading, spacing: 6) {
                            Text("DAY FIRST-RING STREAK")
                            Text("LONGEST · \(s.longestStreak) DAYS")
                        }.font(HardwareType.label)
                        Spacer()
                        HardwareLEDIndicator(isLit: s.currentStreak > 0, color: p.accentSecondary)
                    }.padding().foregroundStyle(p.lcdPrimaryDigit).background(p.lcdCavity, in: RoundedRectangle(cornerRadius: 16))
                    HStack {
                        metric("AVG DISARM", String(format: "%.1fs", s.averageDisarmSeconds))
                        metric("PERSONAL BEST", s.personalBestSeconds.map { String(format: "%.1fs", $0) } ?? "—")
                        metric("SNOOZES AVOIDED", String(s.totalCleanWakes))
                    }
                    Text("LAST 90 DAYS").etched(p)
                    DotMatrixCalendarCanvas(palette: p, cells: s.ninetyDayGrid, detail: data.detail)
                        .accessibilityIdentifier("telemetry_grid")
                    ForEach(data.logs.prefix(7), id: \.id) { log in
                        Text(data.row(log)).font(HardwareType.label).lineLimit(1).minimumScaleFactor(0.65)
                    }
                }
            }
            ExportCardButton(model: model)
        }.padding(20).foregroundStyle(p.primaryInk).background(HardwareChassisBackground(palette: p))
    }
    private func metric(_ name: String, _ value: String) -> some View {
        VStack { Text(value).font(.title3.monospacedDigit()); Text(name).font(HardwareType.label) }
            .frame(maxWidth: .infinity).lineLimit(1).minimumScaleFactor(0.6)
    }
}
