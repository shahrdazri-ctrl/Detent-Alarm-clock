import SwiftUI

@MainActor struct NightstandDockView: View {
    let model: ConsoleViewModel
    @State private var dock = NightstandDockViewModel()
    @State private var next = SharedAlarmSnapshot()
    @State private var previousIdle = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase
    private let amber = Color(hex: 0xFF8C1A)

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: reduced ? 1 : 1.0 / 15, paused: phase != .active)) { tick in
                let offset = NightstandDockViewModel.offset(at: tick.date)
                let overlay = min(0.88, max(0, 1 - model.prefs.nightstandDimLevel))
                ZStack {
                    Color.black.ignoresSafeArea()
                    clock(tick.date)
                        .padding(.horizontal, 18)
                        .offset(offset).animation(reduced ? nil : .easeInOut(duration: 1.2), value: offset)
                    VStack {
                        Spacer()
                        HStack {
                            alarm
                            Spacer()
                            if model.mixer.running {
                                Text("WIND-DOWN \(Int(ceil(Double(model.mixer.remaining(at: tick.date)) / 60)))M")
                            }
                            if dock.controls {
                                Button("EXIT DOCK") { model.router.panel = nil }.frame(minHeight: 44)
                                    .accessibilityIdentifier("dock_exit")
                            }
                        }.font(HardwareType.label).lineLimit(1).minimumScaleFactor(0.55)
                        .padding(.horizontal, 16).frame(height: 52)
                    }
                    if dock.dimVisible {
                        HStack {
                            VStack {
                                Text("DIM \(Int(overlay * 100))%").font(HardwareType.label)
                                Capsule().fill(amber.opacity(0.18)).frame(width: 4, height: 100)
                                    .overlay(alignment: .bottom) { Capsule().frame(width: 4, height: 100 * (1 - overlay)) }
                            }
                            Spacer()
                        }.padding()
                    }
                    Color.black.opacity(overlay).allowsHitTesting(false).ignoresSafeArea()
                }.foregroundStyle(amber).tint(amber)
            }
            .contentShape(Rectangle())
            .simultaneousGesture(TapGesture().onEnded { dock.show() })
            .simultaneousGesture(DragGesture(minimumDistance: 4).onChanged { value in
                dock.change(model.prefs, translation: value.translation.height, height: geo.size.height)
            }.onEnded { _ in dock.start = nil; model.save() })
        }
        .task {
            while !Task.isCancelled {
                next = model.services.store.loadSnapshot()
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
            }
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear {
            previousIdle = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
            dock.show()
        }
        .onChange(of: phase) { _, state in
            UIApplication.shared.isIdleTimerDisabled = state == .active ? true : previousIdle
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = previousIdle }
    }

    private func clock(_ date: Date) -> some View {
        let h = Calendar.current.component(.hour, from: date)
        let m = Calendar.current.component(.minute, from: date)
        let full = model.prefs.use24HourClock
        let hour = full ? h : (h + 11) % 12 + 1
        let pulse = 0.675 + 0.325 * sin(date.timeIntervalSinceReferenceDate * 2 * .pi)
        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(String(format: "%02d", hour))
            Text(":").opacity(reduced ? 1 : pulse)
            Text(String(format: "%02d", m))
            if !full { Text(h < 12 ? " AM" : " PM").font(.title3.monospaced()) }
        }.font(HardwareType.dock).lineLimit(1).minimumScaleFactor(0.48)
        .accessibilityElement(children: .ignore).accessibilityLabel(date.formatted(date: .omitted, time: .shortened))
    }

    private var alarm: some View {
        return HStack(spacing: 6) {
            HardwareLEDIndicator(isLit: next.nextAlarmIsArmed, color: amber)
            if next.nextAlarmIsArmed {
                Text(String(format: "ALARM %02d:%02d · ", next.nextAlarmHour, next.nextAlarmMinute)
                    + (next.descriptor?.disarmType.displayName ?? next.nextAlarmDisarmTag))
            } else { Text("NO ALARM ARMED") }
        }
    }
}
