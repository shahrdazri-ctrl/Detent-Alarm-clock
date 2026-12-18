import SwiftUI
import WidgetKit

struct ClockEntry: TimelineEntry {
    let date: Date
}

struct ClockProvider: TimelineProvider {
    func placeholder(in context: Context) -> ClockEntry { ClockEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (ClockEntry) -> Void) {
        completion(ClockEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ClockEntry>) -> Void) {
        let now = Date()
        let start = Calendar.current.dateInterval(of: .minute, for: now)?.start ?? now
        let entries = (0..<60).map { ClockEntry(date: start.addingTimeInterval(Double($0 * 60))) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct ClockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DetentClock", provider: ClockProvider()) { entry in
            VStack(alignment: .leading) {
                Text("DETENT").font(.caption.bold())
                Text(entry.date, style: .time).font(.title2.monospacedDigit())
            }
            .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("DETENT")
        .description("Local time")
        .supportedFamilies([.systemSmall])
    }
}

@main
struct DetentWidgetBundle: WidgetBundle {
    var body: some Widget { ClockWidget() }
}
