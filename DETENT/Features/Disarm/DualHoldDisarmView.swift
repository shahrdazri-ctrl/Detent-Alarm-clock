import SwiftUI

@MainActor struct DualHoldDisarmView: View {
    let palette: HardwareThemePalette
    let solved: () -> Void
    @State private var engine: DualHoldEngine
    @State private var left = false
    @State private var right = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    init(palette: HardwareThemePalette, difficulty: DisarmDifficulty, solved: @escaping () -> Void) {
        self.palette = palette
        self.solved = solved
        _engine = State(initialValue: DualHoldEngine(difficulty: difficulty))
    }

    var body: some View {
        VStack(spacing: 18) {
            Text("DUAL-HOLD IGNITION").etched(palette)
            ZStack {
                MachinedDial(palette: palette, diameter: 186, radians: reduced ? 0 : engine.progress * .pi * 4,
                             graduations: 60, showsIndex: false)
                Circle().fill(palette.lcdCavity).frame(width: 128)
                Circle().stroke(palette.cavityShadow, lineWidth: 10).frame(width: 126)
                Circle().trim(from: 0, to: engine.progress)
                    .stroke(palette.hardwareAccent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .frame(width: 126).rotationEffect(.degrees(-90))
                Text(engine.progress, format: .percent.precision(.fractionLength(0))).font(HardwareType.counter).foregroundStyle(palette.lcdPrimaryDigit)
            }.frame(height: 194)
            Text("HOLD BOTH PADS · " + String(format: "%.1f S", engine.requiredSeconds)).etched(palette)
            HStack(spacing: 24) {
                pad("L", left, "dualhold_left_pad")
                pad("R", right, "dualhold_right_pad")
            }.frame(height: 180).overlay {
                MultiTouchIgnitionOverlay(onPadsChanged: pads)
            }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-UITEST_SIMULATE_HOLD") {
                Button("Simulate hold") { pads(true, true) }
            }
            #endif
        }
        .onDisappear { pads(false, false) }
        .onChange(of: phase) { _, state in if state != .active { pads(false, false) } }
        .task {
            var last = ProcessInfo.processInfo.systemUptime
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(33)) } catch { return }
                let now = ProcessInfo.processInfo.systemUptime
                let state = engine.tick(leftPressed: left, rightPressed: right, dt: min(0.08, now - last))
                last = now
                if state == .solved { pads(false, false); solved(); return }
                if left && right { TactileEngine.shared.updateTurbine(progress: Float(engine.progress)) }
            }
        }
    }

    private func pads(_ l: Bool, _ r: Bool) {
        left = l
        right = r
        if !l || !r { TactileEngine.shared.stopTurbine() }
    }

    private func pad(_ label: String, _ pressed: Bool, _ id: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24).fill(palette.lcdCavity)
            KeySurface(palette: palette, selected: pressed, down: pressed, radius: 20)
                .overlay {
                    ForEach(1...4, id: \.self) { i in
                        Circle().strokeBorder((pressed ? Color.black : palette.primaryInk).opacity(0.09), lineWidth: 1.5)
                            .padding(CGFloat(i * 7))
                    }
                }
                .padding(7)
                .offset(y: pressed && !reduced ? 3 : 0)
                .animation(reduced ? nil : .spring(duration: 0.18), value: pressed)
            VStack(spacing: 12) {
                Image(systemName: "touchid").font(.largeTitle)
                Text(label).font(HardwareType.counter)
            }.foregroundStyle(pressed ? .black : palette.primaryInk)
        }.accessibilityElement(children: .ignore).accessibilityLabel(label).accessibilityIdentifier(id)
    }
}
