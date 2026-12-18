import SwiftUI

@MainActor struct AlarmConfigSheet: View {
    let model: ConsoleViewModel
    @State private var playing: AlarmTone?
    @State private var ritual: DisarmType?
    @State private var lockedTone: AlarmTone?
    @State private var audition: Task<Void, Never>?
    private var p: HardwareThemePalette { model.palette }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                TextField("WAKE", text: Binding(get: { model.active.label }, set: {
                    model.active.label = String($0.uppercased().prefix(18))
                    model.changed()
                }))
                .textInputAutocapitalization(.characters).autocorrectionDisabled()
                .font(.system(.headline, design: .monospaced)).foregroundStyle(p.lcdPrimaryDigit)
                .padding(12).background(p.lcdCavity, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityIdentifier("alarm_label")
                if model.active.slotNumber > 1 {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        model.removeSlot(model.active)
                        model.router.panel = nil
                    }.labelStyle(.iconOnly)
                }
                Button("DONE") { model.router.panel = nil }.font(HardwareType.label)
            }
            HStack {
                ForEach(ConfigTab.allCases) { tab in
                    IndustrialKeycapButton(palette: p, selected: model.router.tab == tab, action: {
                        model.router.tab = tab
                        stop()
                    }) { Text(tab.rawValue) }
                }
            }
            ScrollView {
                VStack(spacing: 12) {
                    switch model.router.tab {
                    case .tone: tones
                    case .disarm: rituals
                    case .failsafe: failsafe
                    }
                }.padding(.vertical, 10)
            }
        }
        .padding(20).foregroundStyle(p.primaryInk).background(p.chassisPlate)
        .presentationDetents([.medium, .large])
        .onDisappear {
            stop()
            if model.active.label.trimmingCharacters(in: .whitespaces).isEmpty { model.active.label = "WAKE" }
            model.save()
        }
    }

    private func stop() {
        audition?.cancel()
        playing = nil
        Task { await model.services.audio.stopPreview() }
    }

    private func listen(_ tone: AlarmTone) {
        audition?.cancel()
        playing = tone
        audition = Task {
            do {
                try await model.services.audio.previewTone(tone)
                try await Task.sleep(for: .seconds(4))
                await model.services.audio.stopPreview()
                playing = nil
            } catch is CancellationError { return }
            catch { playing = nil; model.router.issue = error.localizedDescription }
        }
    }

    private var tones: some View {
        ForEach(AlarmTone.allCases) { tone in
            HStack {
                Button {
                    if playing == tone { stop() } else { listen(tone) }
                } label: {
                    HStack {
                        Image(systemName: playing == tone ? "waveform" : "play.fill")
                            .symbolEffect(.variableColor.iterative, isActive: playing == tone)
                            .frame(width: 28).foregroundStyle(p.hardwareAccent)
                        VStack(alignment: .leading) {
                            Text(tone.displayName).font(HardwareType.label)
                            Text(tone.subtitle).font(.caption).foregroundStyle(p.secondaryInk)
                        }
                    }.frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                }.accessibilityIdentifier("preview_" + tone.rawValue)
                Button(model.alarm.tone == tone ? "✓" : (tone.isPro && !model.isPro ? "SELECT · PRO" : "SELECT")) {
                    if tone.isPro && !model.isPro { lockedTone = tone; listen(tone) }
                    else { lockedTone = nil; model.active.toneRaw = tone.rawValue; model.changed(); model.click() }
                }.font(HardwareType.label).frame(minHeight: 44)
            }.buttonStyle(.plain)
            if lockedTone == tone {
                IndustrialKeycapButton(palette: p, selected: true, action: { model.router.upgrade = .proChimes }) {
                    Text("UNLOCK PRO CHIMES")
                }
            }
        }
    }

    private var rituals: some View {
        let selected = ritual ?? model.alarm.disarmType
        return VStack(spacing: 14) {
            ForEach(DisarmType.allCases) { type in
                Button {
                    ritual = type
                    if !type.isPro || model.isPro { model.active.disarmTypeRaw = type.rawValue; model.changed() }
                    model.click()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(type.displayName).font(HardwareType.label)
                            Text(type.summaryCopy).font(.caption)
                        }
                        Spacer()
                        if type.isPro && !model.isPro { Text("PRO").etched(p) }
                        Image(systemName: type == selected ? "checkmark.circle.fill" : "circle")
                    }.padding(10).background(p.chassisBase, in: RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain)
            }
            HStack {
                ForEach(DisarmDifficulty.allCases) { difficulty in
                    IndustrialKeycapButton(palette: p, selected: model.alarm.difficulty == difficulty, action: {
                        model.active.difficultyRaw = difficulty.rawValue
                        model.changed()
                        model.click()
                    }) { Text(difficulty.displayName) }
                }
            }
            IndustrialKeycapButton(palette: p, action: { model.router.panel = nil; model.router.audition = selected }) { Text("TEST THIS RITUAL") }
            if selected.isPro && !model.isPro {
                Button("UNLOCK PRO RITUALS") { model.router.upgrade = .proDisarm }
            }
        }
    }

    private var failsafe: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("SNOOZE").etched(p)
            HStack {
                ForEach(SnoozeMode.allCases) { mode in
                    IndustrialKeycapButton(palette: p, selected: model.alarm.snoozeMode == mode, action: {
                        model.active.snoozeModeRaw = mode.rawValue
                        model.changed()
                        model.click()
                    }) { Text(mode.displayName) }
                }
            }
            Toggle("5-MINUTE WAKE CHECK", isOn: Binding(get: { model.active.wakeCheckEnabled }, set: { value in
                if value && !model.isPro { model.router.upgrade = .proDisarm }
                else { model.active.wakeCheckEnabled = value; model.changed() }
            })).font(HardwareType.label).tint(p.accentSecondary)
            Text("5 min after disarm, confirm you’re up within 90s or a backup alarm fires.").font(HardwareType.body)
        }
    }
}
