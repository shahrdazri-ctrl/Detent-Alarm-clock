import SwiftUI

@MainActor struct BreakerPanelDisarmView: View {
    let palette: HardwareThemePalette
    let solved: () -> Void
    @State private var engine: BreakerPanelEngine
    @State private var flash: Int?
    @State private var replay = 0
    @State private var rejected = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    init(palette: HardwareThemePalette, difficulty: DisarmDifficulty, seed: UInt64? = nil, solved: @escaping () -> Void) {
        self.palette = palette
        self.solved = solved
        _engine = State(initialValue: BreakerPanelEngine(difficulty: difficulty, seed: seed))
    }

    var body: some View {
        let memory = engine.difficulty == .heavy
        let next = memory ? flash : engine.expectedSwitchIndex
        VStack(spacing: 24) {
            Text("BREAKER PANEL").etched(palette)
            Text(memory ? (flash == nil ? "REPEAT SEQUENCE" : "MEMORIZE") :
                String(format: "NEXT · B-%02d", (next ?? 0) + 1))
                .font(HardwareType.counter).minimumScaleFactor(0.65).lineLimit(1)
                .foregroundStyle(palette.lcdPrimaryDigit)
                .frame(maxWidth: .infinity, minHeight: 80)
                .background(palette.lcdCavity, in: RoundedRectangle(cornerRadius: 16))
                .modifier(RecessedLCDModifier(palette: palette))
            HStack(spacing: 8) {
                ForEach(engine.sequence.indices, id: \.self) { i in
                    HardwareLEDIndicator(isLit: i < engine.currentStep, color: palette.accentSecondary)
                }
                Text("\(engine.currentStep) / \(engine.sequence.count)").etched(palette)
            }
            HStack(spacing: 8) {
                ForEach(0..<4, id: \.self) { i in
                    Button { flip(i) } label: {
                        VStack(spacing: 12) {
                            HardwareLEDIndicator(isLit: rejected || next == i, color: rejected ? palette.dangerRed : palette.hardwareAccent)
                                .scaleEffect(next == i ? 1.7 : 1.1)
                                .symbolEffect(.pulse, isActive: !reduced && next == i)
                            ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(palette.lcdCavity)
                                SwitchCap(palette: palette, engaged: engine.latchedSwitches.contains(i))
                                    .frame(height: 68).padding(.horizontal, 5)
                                    .rotation3DEffect(.degrees(reduced ? 0 : (engine.latchedSwitches.contains(i) ? 9 : -9)),
                                                      axis: (x: 1, y: 0, z: 0))
                                    .offset(y: engine.latchedSwitches.contains(i) ? -38 : 38)
                            }.frame(height: 158)
                            Text(String(format: "B-%02d", i + 1)).font(HardwareType.label)
                        }.padding(8).background(KeySurface(palette: palette))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(
                                next == i ? palette.hardwareAccent : .clear, lineWidth: 2))
                    }.buttonStyle(.plain).disabled(flash != nil || rejected)
                    .accessibilityIdentifier("breaker_\(i + 1)")
                }
            }
            if memory {
                IndustrialKeycapButton(palette: palette, action: { replay += 1 }) { Text("REPLAY SEQUENCE") }
            }
        }.task(id: replay) {
            guard memory else { return }
            for i in engine.sequence {
                flash = i
                do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
            }
            flash = nil
        }
    }

    private func flip(_ index: Int) {
        var copy = engine
        let event = copy.flipBreaker(index: index)
        let fault = copy.currentStep == 0
        withAnimation(reduced ? .easeInOut(duration: 0.16) :
            .spring(response: fault ? 0.28 : 0.22, dampingFraction: fault ? 0.48 : 0.68)) {
            engine = copy
            rejected = fault
        }
        if fault {
            TactileEngine.shared.play(try HapticEventLibrary.breakerSpringReject())
            Task {
                await ProceduralAudioEngine.shared.play(.breakerReject)
                try? await Task.sleep(for: .milliseconds(350))
                rejected = false
            }
        } else {
            TactileEngine.shared.play(try HapticEventLibrary.breakerSwitchFlip())
            Task { await ProceduralAudioEngine.shared.play(.breakerSnap) }
            if event == .solved { solved() }
        }
    }
}
