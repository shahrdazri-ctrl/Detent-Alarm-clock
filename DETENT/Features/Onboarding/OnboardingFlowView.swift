import SwiftUI

@MainActor struct OnboardingFlowView: View {
    let model: ConsoleViewModel
    @State private var flow = OnboardingViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var p: HardwareThemePalette { .palette(for: .dieterChalk) }
    private var page: Int { flow.step == .spinDial ? 1 : (flow.step == .crackSafe ? 2 : 3) }

    var body: some View {
        if flow.step == .foundingPaywall {
            PaywallView(palette: p, context: .onboarding, billing: model.billing, onDismiss: finish, onUnlocked: finish)
        } else {
            GeometryReader { geo in
                let height = max(geo.size.height, 610)
                let compact = height < 700
                ScrollView {
                    VStack(alignment: .leading, spacing: compact ? 13 : 19) {
                        HStack {
                            DetentMark(palette: p)
                            Spacer()
                            Text("0\(page) / 03").font(HardwareType.label)
                            ForEach(1...3, id: \.self) { index in
                                Capsule().fill(index <= page ? p.hardwareAccent : p.cavityShadow)
                                    .frame(width: 14, height: 5)
                            }
                        }
                        Spacer(minLength: 0)
                        switch flow.step {
                        case .spinDial:
                            heading("Set your alarm", "Turn the dial to change the time. Tap the center for one-minute steps.")
                            RecessedLCDDisplay(palette: p, hour: model.active.hour, minute: model.active.minute,
                                use24HourClock: model.prefs.use24HourClock, isArmed: false, alarmLabel: model.active.label,
                                nextFireDate: nil, instruction: model.hint ?? "ARM ON THE CONSOLE",
                                onTapTime: model.togglePeriod)
                                .frame(height: compact ? 136 : 164)
                            KnurledRotaryWheel(palette: p, diameter: compact ? 196 : 258, isFineMode: model.fine,
                                onToggleFineMode: { model.fine.toggle(); model.click() },
                                onStepDelta: { flow.spin($0, $1, model: model) })
                                .frame(maxWidth: .infinity)
                            Spacer(minLength: 0)
                            IndustrialKeycapButton(palette: p, selected: true, action: {
                                flow.started = .now
                                flow.step = .crackSafe
                            }) {
                                Label(flow.ready ? "TRY THE LOCK" : "CONTINUE", systemImage: "arrow.right")
                                    .frame(height: 50)
                            }.accessibilityIdentifier("onboarding_step1_continue")
                        case .crackSafe:
                            heading("Try the lock", flow.success ?? "Follow the arrow to each number. Turn slowly as you get close.")
                            SafeCrackerDisarmView(palette: p, difficulty: .light, solved: flow.solved)
                                .frame(height: compact ? 348 : 460)
                                .task {
                                    try? await model.services.audio.previewTone(.dieterPulse, volume: 0.5)
                                    try? await Task.sleep(for: .milliseconds(2500))
                                    await model.services.audio.stopPreview()
                                }
                            Spacer(minLength: 0)
                            IndustrialKeycapButton(palette: p, action: { flow.step = .requestAlarmKit }) {
                                Text("SKIP PREVIEW")
                            }.accessibilityIdentifier("onboarding_skip_preview")
                        case .requestAlarmKit:
                            Horizon(palette: p, hour: model.active.hour, minute: model.active.minute)
                                .frame(height: compact ? 184 : 245)
                                .background(p.lcdCavity).clipShape(RoundedRectangle(cornerRadius: 24))
                            heading("Let DETENT ring", "Allow system alarms so your iPhone can wake you through Silent Mode and Focus, even with DETENT closed.")
                            Label("Flip the switch on the console to arm your alarm.", systemImage: "power")
                                .font(HardwareType.body)
                            Spacer(minLength: 0)
                            IndustrialKeycapButton(palette: p, selected: true, action: enable) {
                                Text("ENABLE SYSTEM ALARMS")
                            }.accessibilityIdentifier("onboarding_enable_alarmkit")
                        case .foundingPaywall: EmptyView()
                        }
                    }
                    .foregroundStyle(p.primaryInk)
                    .padding(20)
                    .frame(maxWidth: 480, minHeight: height)
                    .frame(maxWidth: .infinity)
                    .animation(reduced ? nil : .snappy(duration: 0.32), value: page)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background(HardwareChassisBackground(palette: p))
        }
    }

    private func heading(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 34, weight: .heavy)).tracking(-1.2)
            Text(detail).font(.body).foregroundStyle(p.secondaryInk).fixedSize(horizontal: false, vertical: true)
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
