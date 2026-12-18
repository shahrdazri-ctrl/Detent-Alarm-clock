import SwiftUI

@MainActor struct WindDownDrawerView: View {
    let model: ConsoleViewModel
    private var p: HardwareThemePalette { model.palette }
    private var mixer: WindDownViewModel { model.mixer }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                MachinedSpeakerGrille()
                Text("BEDTIME WIND-DOWN // PROCEDURAL DSP").etched(p).lineLimit(1).minimumScaleFactor(0.65)
                Spacer()
                Button("Close", systemImage: "xmark", action: close).labelStyle(.iconOnly).frame(width: 44, height: 44)
            }
            TimelineView(.periodic(from: .now, by: 1)) { tick in
                let left = mixer.running ? mixer.remaining(at: tick.date) :
                    (model.isPro ? model.prefs.windDownDurationMinutes * 60 : 15)
                HStack {
                    HardwareLEDIndicator(isLit: mixer.running, color: p.accentSecondary)
                    Text(model.isPro ? "FADE-OUT" : (mixer.running ? "LIVE PREVIEW" : "PREVIEW"))
                        .font(HardwareType.label)
                    Spacer()
                    Text(String(format: "%02d:%02d", left / 60, left % 60)).font(HardwareType.counter)
                }.padding(14).foregroundStyle(p.lcdPrimaryDigit)
                    .background(p.lcdCavity, in: RoundedRectangle(cornerRadius: 14))
                    .modifier(RecessedLCDModifier(palette: p))
            }
            HStack(spacing: 14) {
                fader("BROWN", \.windDownBrownLevel)
                fader("RAIN", \.windDownRainLevel)
                fader("FAN", \.windDownFanLevel)
            }.frame(minHeight: 150, maxHeight: 320)
            HStack {
                ForEach([15, 30, 45, 60], id: \.self) { minutes in
                    IndustrialKeycapButton(palette: p, selected: model.prefs.windDownDurationMinutes == minutes, action: {
                        model.prefs.windDownDurationMinutes = minutes
                        model.click()
                        if model.isPro && mixer.running { mixer.start(model, dock: false) }
                    }) { Text("\(minutes)M") }
                }
            }
            IndustrialKeycapButton(palette: p, selected: true, action: {
                if model.isPro { mixer.start(model, dock: true) }
                else {
                    if mixer.running { Task { await model.services.audio.fadeWindDown() } }
                    model.router.upgrade = .windDown
                }
            }) {
                Text(model.isPro ? "START WIND-DOWN & DOCK" : "START \(model.prefs.windDownDurationMinutes)M FADE-OUT")
            }
            HStack {
                if mixer.running { Button("STOP AUDIO") { mixer.stop() }.font(HardwareType.label) }
                Button(action: close) {
                    Capsule().fill(p.secondaryInk).frame(width: 44, height: 4).frame(maxWidth: .infinity, minHeight: 30)
                }.accessibilityLabel("Close mixer")
            }
        }
        .padding(.horizontal, 20).padding(.bottom, 8).foregroundStyle(p.primaryInk)
        .background(HardwareChassisBackground(palette: p))
        .simultaneousGesture(DragGesture(minimumDistance: 10).onEnded { value in
            if value.startLocation.y < 60 && value.translation.height < -42 { close() }
        })
    }

    private func close() {
        model.save()
        model.router.panel = nil
    }

    private func fader(_ title: String, _ key: ReferenceWritableKeyPath<UserPreferencesModel, Double>) -> some View {
        BrushedMetalFader(palette: p, title: title, level: Binding(get: { model.prefs[keyPath: key] }, set: {
            model.prefs[keyPath: key] = $0
            mixer.adjust(model)
        })) { _ in model.click() }.accessibilityIdentifier("winddown_" + title.lowercased())
    }
}
