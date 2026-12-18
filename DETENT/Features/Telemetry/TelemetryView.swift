import SwiftUI

struct TelemetryView: View {
    let model: ConsoleViewModel
    private var p: HardwareThemePalette { model.palette }
    var body: some View {
        let data = TelemetryViewModel(model)
        let s = data.summary
        VStack(spacing: 14) {
            HStack {
                Text("Wake history").font(.title.bold())
                Spacer()
                Button("Done") { model.router.panel = nil }.frame(minHeight: 44)
            }
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("FIRST-RING STREAK").font(HardwareType.label).tracking(1.2)
                            HStack(alignment: .firstTextBaseline) {
                                Text("\(s.currentStreak)").font(.system(size: 56, weight: .bold, design: .rounded))
                                Text(s.currentStreak == 1 ? "day" : "days").font(.title3.bold())
                            }
                            Text("BEST  /  \(s.longestStreak) DAYS").font(HardwareType.label)
                                .foregroundStyle(p.lcdSecondaryText)
                        }.padding(.leading, 18)
                        Spacer(minLength: 0)
                        Horizon(palette: p, hour: 7).frame(maxWidth: 178)
                    }
                    .foregroundStyle(p.lcdPrimaryDigit).frame(height: 144)
                    .background(p.lcdCavity).clipShape(RoundedRectangle(cornerRadius: 20))
                    HStack {
                        metric("AVG DISARM", String(format: "%.1fs", s.averageDisarmSeconds))
                        Divider()
                        metric("FASTEST", s.personalBestSeconds.map { String(format: "%.1fs", $0) } ?? "—")
                        Divider()
                        metric("FIRST RINGS", String(s.totalCleanWakes))
                    }
                    VStack(spacing: 12) {
                        HStack {
                            Text("LAST 90 DAYS").etched(p)
                            Spacer()
                            Image(systemName: "hand.tap")
                            Text("Select a day").font(.caption)
                        }
                        DotMatrixCalendarCanvas(palette: p, cells: s.ninetyDayGrid, detail: data.detail)
                            .accessibilityIdentifier("telemetry_grid")
                        HStack(spacing: 7) {
                            Circle().fill(p.hardwareAccent).frame(width: 9, height: 9)
                            Text("First ring")
                            Circle().strokeBorder(p.dangerRed, lineWidth: 2).frame(width: 10, height: 10)
                            Text("Miss")
                            Circle().fill(p.cavityShadow.opacity(0.4)).frame(width: 9, height: 9)
                            Text("No alarm")
                        }.font(.caption)
                    }
                    .padding(14).background(p.chassisPlate, in: RoundedRectangle(cornerRadius: 16))
                    Text("RECENT MORNINGS").etched(p).frame(maxWidth: .infinity, alignment: .leading)
                    if data.logs.isEmpty {
                        Text("Your first alarm will start your wake history.").font(.body).foregroundStyle(p.secondaryInk)
                    }
                    ForEach(data.logs.prefix(7), id: \.id) { log in
                        HStack(spacing: 10) {
                            Image(systemName: log.isCleanFirstRing ? "checkmark.circle.fill" : "moon.zzz.fill")
                                .foregroundStyle(log.isCleanFirstRing ? p.accentSecondary : p.dangerRed)
                            Text(log.disarmedAt.formatted(.dateTime.month(.abbreviated).day().hour().minute()))
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(DisarmType(rawValue: log.disarmTypeRaw)?.shortTag ?? "WAKE").font(HardwareType.label)
                            Text(String(format: "%.1fs", log.disarmDurationSeconds)).font(.subheadline.monospacedDigit())
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(data.row(log))
                        Divider()
                    }
                }
            }.scrollIndicators(.hidden)
            ExportCardButton(model: model)
        }.padding(20).foregroundStyle(p.primaryInk).background(HardwareChassisBackground(palette: p))
    }

    private func metric(_ name: String, _ value: String) -> some View {
        VStack {
            Text(value).font(.title2.bold().monospacedDigit())
            Text(name).font(HardwareType.label).foregroundStyle(p.secondaryInk)
        }
        .frame(maxWidth: .infinity).lineLimit(1).minimumScaleFactor(0.7)
    }
}
