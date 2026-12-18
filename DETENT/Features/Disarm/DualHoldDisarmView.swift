import SwiftUI

@MainActor struct DualHoldDisarmView: View {
    let palette: HardwareThemePalette
    let solved: () -> Void
    @State private var engine: DualHoldEngine
    @State private var left = false
    @State private var right = false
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
                Circle().stroke(palette.cavityShadow, lineWidth: 10)
                Circle().trim(from: 0, to: engine.progress)
                    .stroke(palette.hardwareAccent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(engine.progress, format: .percent.precision(.fractionLength(0))).font(HardwareType.counter)
            }.frame(height: 144)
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
            RoundedRectangle(cornerRadius: 20).fill((pressed ? palette.hardwareAccent : palette.wheelBody).gradient)
                .padding(6).hardwareShadow(palette)
            VStack(spacing: 12) {
                Image(systemName: "hand.point.up.fill").font(.largeTitle)
                Text(label).font(HardwareType.counter)
            }.foregroundStyle(pressed ? .black : palette.primaryInk)
        }.accessibilityElement(children: .ignore).accessibilityLabel(label).accessibilityIdentifier(id)
    }
}
