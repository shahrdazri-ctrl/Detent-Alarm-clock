import SwiftUI

@MainActor struct WakeCheckOverlayView: View {
    let model: ConsoleViewModel
    let check: PendingWakeCheck
    @State private var holding = false
    @State private var error: String?

    var body: some View {
        let p = model.palette
        VStack(spacing: 24) {
            Text("STILL AWAKE?").font(HardwareType.counter)
            TimelineView(.periodic(from: .now, by: 0.2)) { tick in
                let left = max(0, check.deadline.timeIntervalSince(tick.date))
                let seconds = Int(ceil(left))
                ZStack {
                    Circle().stroke(p.cavityShadow, lineWidth: 12)
                    Circle().trim(from: 0, to: min(1, left / 90)).stroke(p.hardwareAccent, lineWidth: 12)
                        .rotationEffect(.degrees(-90))
                    Text(String(format: "%02d:%02d", seconds / 60, seconds % 60)).font(HardwareType.counter)
                }.frame(width: 200, height: 200)
            }
            Text("Hold 1.2 seconds to cancel the 5-minute backup alarm.").font(HardwareType.body)
            Text("HOLD TO CONFIRM I'M UP").font(.headline).foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 80)
                .background(alignment: .leading) {
                    Color.white.opacity(0.38).scaleEffect(x: holding ? 1 : 0, anchor: .leading)
                        .animation(.linear(duration: holding ? 1.2 : 0), value: holding)
                }.background(p.hardwareAccent).clipShape(RoundedRectangle(cornerRadius: 16))
                .hardwareShadow(p)
                .onLongPressGesture(minimumDuration: 1.2, perform: confirm, onPressingChanged: { holding = $0 })
            if let error { Text(error).font(.caption) }
        }.padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(p.primaryInk).background(HardwareChassisBackground(palette: p))
            .task {
                do { try await Task.sleep(for: .seconds(max(0, check.deadline.timeIntervalSinceNow))) } catch { return }
                await model.router.inspect(model)
            }
    }

    private func confirm() {
        if model.services.store.pendingWakeCheck() != check { model.router.wake = nil; return }
        Task {
            do {
                try await model.services.wakeChecks.confirm(check, now: .now)
                model.setWakeResult(check.alarmID, passed: true)
                model.services.tactile.play(try HapticEventLibrary.armSwitchRelease())
                model.router.wake = nil
            } catch { self.error = error.localizedDescription }
        }
    }
}
