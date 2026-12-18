import SwiftUI
import WidgetKit

struct LockScreenCircularWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DetentDial", provider: AlarmProvider()) { entry in
            ZStack {
                ForEach(0..<12, id: \.self) { i in
                    VStack {
                        Capsule().frame(width: 2, height: 5)
                        Spacer()
                    }.rotationEffect(.degrees(Double(i * 30)))
                }
                Text(entry.snapshot.time.prefix(5)).font(.headline.monospacedDigit()).lineLimit(1)
                    .minimumScaleFactor(0.5).padding(8)
                if entry.snapshot.nextAlarmIsArmed {
                    VStack { Circle().frame(width: 6, height: 6); Spacer() }
                }
            }.containerBackground(.clear, for: .widget).widgetURL(URL(string: "detent://console"))
        }.supportedFamilies([.accessoryCircular]).configurationDisplayName("Alarm dial")
    }
}

struct LockScreenRectangularWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DetentReadout", provider: AlarmProvider()) { entry in
            VStack(alignment: .leading) {
                Text("● DETENT · \(entry.snapshot.currentFirstRingStreak)D STREAK").font(.caption.bold())
                HStack {
                    Text(entry.snapshot.time).font(.title2.bold().monospacedDigit())
                    Text(entry.snapshot.nextAlarmDisarmTag).font(.caption2)
                }
            }.lineLimit(1).minimumScaleFactor(0.55).containerBackground(.clear, for: .widget)
                .widgetURL(URL(string: "detent://console"))
        }.supportedFamilies([.accessoryRectangular]).configurationDisplayName("Alarm readout")
    }
}
