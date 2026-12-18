import SwiftUI

@MainActor struct OnboardingFlowView: View {
    let model: ConsoleViewModel
    @State private var flow = OnboardingViewModel()
    private var p: HardwareThemePalette { .palette(for: .dieterChalk) }

    var body: some View {
        if flow.step == .foundingPaywall {
            PaywallView(palette: p, context: .onboarding, billing: model.billing, onDismiss: finish, onUnlocked: finish)
        } else {
            VStack(spacing: 14) {
                MachinedSpeakerGrille()
                switch flow.step {
                case .spinDial:
                    Text("MEET DETENT.").font(HardwareType.counter)
                    Text("Spin the machined dial to set tomorrow’s wake time.").font(HardwareType.body)
                    RecessedLCDDisplay(palette: p, hour: model.active.hour, minute: model.active.minute,
                        use24HourClock: model.prefs.use24HourClock, isArmed: false, alarmLabel: "WAKE",
                        toneDisplayName: "DIETER PULSE", disarmShortTag: "DIAL LOCK", nextFireDate: nil,
                        onTapTime: model.togglePeriod, onTapLabel: model.click)
                        .frame(height: 124).shadow(color: flow.ready ? p.hardwareAccent.opacity(0.5) : .clear, radius: 8)
                    KnurledRotaryWheel(palette: p, diameter: 222, isFineMode: model.fine,
                        onToggleFineMode: { model.fine.toggle() }, onStepDelta: { flow.spin($0, $1, model: model) })
                    IndustrialKeycapButton(palette: p, selected: flow.ready, action: {
                        flow.started = .now
                        flow.step = .crackSafe
                    }) { Text("ARM & TEST DISARM") }.disabled(!flow.ready).accessibilityIdentifier("onboarding_step1_continue")
                case .crackSafe:
                    Text("NO SNOOZING HALF-ASLEEP.").font(.title3.bold())
                    Text(flow.success ?? "Crack 2 mechanical tumblers to silence the alarm.").font(HardwareType.body)
                    SafeCrackerDisarmView(palette: p, difficulty: .light, solved: flow.solved)
                        .task {
                            try? await model.services.audio.previewTone(.dieterPulse, volume: 0.5)
                            try? await Task.sleep(for: .milliseconds(2500))
                            await model.services.audio.stopPreview()
                        }
                    Button("Skip Preview") { flow.step = .requestAlarmKit }.accessibilityIdentifier("onboarding_skip_preview")
                case .requestAlarmKit:
                    ZStack {
                        Image(systemName: "iphone").font(.system(size: 150))
                        Label("DETENT · WAKE", systemImage: "alarm.fill").font(HardwareType.label)
                            .padding().background(p.hardwareAccent, in: Capsule()).hardwareShadow(p)
                    }
                    Text("RINGS THROUGH SILENT & FOCUS.").font(.title.bold())
                    ForEach(["POWERED BY NATIVE iOS ALARMKIT", "WORKS EVEN WHEN APP IS SWIPED CLOSED", "ZERO OVERNIGHT BATTERY DRAIN"], id: \.self) {
                        Text("● " + $0).font(HardwareType.label)
                    }
                    IndustrialKeycapButton(palette: p, selected: true, action: enable) {
                        Text("ENABLE SYSTEM ALARMS")
                    }.accessibilityIdentifier("onboarding_enable_alarmkit")
                case .foundingPaywall: EmptyView()
                }
            }.multilineTextAlignment(.center).padding(18).foregroundStyle(p.primaryInk)
                .frame(maxWidth: .infinity, maxHeight: .infinity).background(HardwareChassisBackground(palette: p))
        }
    }

    private func enable() {
        Task {
            if (try? await model.services.scheduler.requestAuthorization()) == .authorized {
                LocalFunnelLogger.log(.alarmkitGranted)
            }
            flow.step = .foundingPaywall
        }
    }

    private func finish() {
        model.prefs.hasCompletedOnboarding = true
        model.fine = false
        model.save()
    }
}
