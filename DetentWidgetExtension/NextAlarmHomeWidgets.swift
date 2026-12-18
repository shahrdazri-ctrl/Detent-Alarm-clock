import WidgetKit
import SwiftUI

extension SharedAlarmSnapshot {
    var time: String {
        guard nextAlarmIsArmed else { return "OFF" }
        if use24HourClock { return String(format: "%02d:%02d", nextAlarmHour, nextAlarmMinute) }
        return String(format: "%02d:%02d", (nextAlarmHour + 11) % 12 + 1, nextAlarmMinute) + (nextAlarmHour < 12 ? " AM" : " PM")
    }
    var palette: HardwareThemePalette { .palette(for: HardwareTheme(rawValue: activeThemeRaw) ?? .dieterChalk) }
}

struct AlarmEntry: TimelineEntry {
    let date: Date
    let snapshot: SharedAlarmSnapshot
}

struct AlarmProvider: TimelineProvider {
    func placeholder(in context: Context) -> AlarmEntry {
        AlarmEntry(date: .now, snapshot: SharedAlarmSnapshot(nextAlarmIsArmed: true))
    }
    func getSnapshot(in context: Context, completion: @escaping (AlarmEntry) -> Void) {
        completion(AlarmEntry(date: .now, snapshot: AppGroupStore.shared.loadSnapshot()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<AlarmEntry>) -> Void) {
        let now = Date()
        let snapshot = AppGroupStore.shared.loadSnapshot()
        var refresh = now.addingTimeInterval(1800)
        if let next = snapshot.nextAlarmFireDate, next > now { refresh = min(next, refresh) }
        completion(Timeline(entries: [AlarmEntry(date: now, snapshot: snapshot)], policy: .after(refresh)))
    }
}

private struct HomeFace: View {
    let snapshot: SharedAlarmSnapshot
    let wide: Bool

    var body: some View {
        let p = snapshot.palette
        HStack(spacing: 12) {
            VStack(alignment: .leading) {
                HStack {
                    MachinedSpeakerGrille(rows: 2, cols: 3)
                    Spacer()
                    HardwareLEDIndicator(isLit: snapshot.nextAlarmIsArmed, color: p.hardwareAccent)
                }
                Spacer(minLength: 2)
                Text(snapshot.time).font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(snapshot.nextAlarmIsArmed ? p.lcdPrimaryDigit : p.lcdSecondaryText)
                    .frame(maxWidth: .infinity).padding(8).background(p.lcdCavity, in: RoundedRectangle(cornerRadius: 10))
                Spacer(minLength: 2)
                HStack {
                    Text(snapshot.nextAlarmRepeatSummary)
                    Spacer()
                    Image(systemName: "dial.high.fill")
                }
                if wide { Text(snapshot.descriptor?.disarmType.displayName ?? snapshot.nextAlarmDisarmTag) }
            }
            if wide {
                Rectangle().fill(p.chassisBorder).frame(width: 2)
                VStack {
                    Text("FIRST RING")
                    Text("\(snapshot.currentFirstRingStreak)D").font(.system(size: 38, weight: .bold, design: .monospaced))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)) {
                        ForEach(0..<14, id: \.self) { i in
                            let days = snapshot.recentDays ?? []
                            let state = days.indices.contains(i) ? days[i] : .noAlarm
                            Circle().fill(state == .cleanFirstRing ? p.hardwareAccent :
                                (state == .snoozedOrOverridden ? p.dangerRed : p.cavityShadow.opacity(0.5)))
                                .frame(width: 8, height: 8)
                        }
                    }
                }.frame(width: 104)
            }
        }.foregroundStyle(p.primaryInk).font(.system(size: 10, weight: .bold, design: .monospaced))
            .lineLimit(1).minimumScaleFactor(0.45)
            .containerBackground(p.chassisPlate, for: .widget)
            .widgetURL(URL(string: wide ? "detent://telemetry" : "detent://console"))
    }
}

struct NextAlarmSmallWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DetentNext", provider: AlarmProvider()) { HomeFace(snapshot: $0.snapshot, wide: false) }
            .configurationDisplayName("Next alarm").supportedFamilies([.systemSmall])
    }
}

struct NextAlarmStreakMediumWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DetentStreak", provider: AlarmProvider()) { HomeFace(snapshot: $0.snapshot, wide: true) }
            .configurationDisplayName("Alarm and streak").supportedFamilies([.systemMedium])
    }
}
