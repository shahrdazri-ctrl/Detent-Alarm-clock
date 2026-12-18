#if DEBUG
import SwiftUI

struct DebugDiagnosticsView: View {
    let model: ConsoleViewModel
    var body: some View {
        @Bindable var binding = model
        Toggle("Simulated Pro", isOn: $binding.isPro)
        ForEach(DisarmType.allCases) { ritual in
            Button("Test " + ritual.displayName) { model.router.panel = nil; model.router.audition = ritual }
        }
        Button("Test Morning Victory") {
            model.router.panel = nil
            model.router.victory = Victory(entry: WakeLogEntry(), practice: true)
        }
        Button("Test 5-Min Wake Check") {
            model.router.panel = nil
            model.router.wake = PendingWakeCheck(alarmID: UUID(), deadline: Date().addingTimeInterval(90))
        }
        TimelineView(.periodic(from: .now, by: 2)) { _ in
            if let data = try? JSONEncoder().encode(model.services.store.loadSnapshot()) {
                Text(String(decoding: data, as: UTF8.self)).font(.caption2.monospaced())
            }
        }
        ForEach(LocalFunnelLogger.shared.events.indices, id: \.self) { i in
            Text(LocalFunnelLogger.shared.events[i].1.rawValue).font(.caption.monospaced())
        }
    }
}
#endif
