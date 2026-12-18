import SwiftUI

@MainActor struct SafeCrackerDisarmView: View {
    let palette: HardwareThemePalette
    let solved: () -> Void
    @State private var engine: SafeCrackerEngine
    @State private var tracker = RotaryWheelTracker()
    @State private var lastTick: Date?
    @State private var status = "TURN SLOWLY TO LOCK"

    init(palette: HardwareThemePalette, difficulty: DisarmDifficulty, seed: UInt64? = nil, solved: @escaping () -> Void) {
        self.palette = palette
        self.solved = solved
        _engine = State(initialValue: SafeCrackerEngine(difficulty: difficulty, seed: seed))
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("SAFE-CRACKER").font(HardwareType.label)
                Spacer()
                ForEach(engine.targets.indices, id: \.self) { i in
                    HardwareLEDIndicator(isLit: i < engine.lockedCount, color: palette.accentSecondary)
                }
                Text("TUMBLERS  \(engine.lockedCount) / \(engine.targets.count)").etched(palette)
            }
            Text((engine.activeDirection?.label ?? "LOCKED") + String(format: "   %02d", engine.activeTarget ?? engine.currentTick))
                .font(HardwareType.counter).minimumScaleFactor(0.6).lineLimit(1)
                .foregroundStyle(palette.lcdPrimaryDigit).frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(palette.lcdCavity, in: RoundedRectangle(cornerRadius: 16))
                .modifier(RecessedLCDModifier(palette: palette))
            GeometryReader { geo in
                let size = min(geo.size.width, geo.size.height)
                dial(size).position(x: geo.size.width / 2, y: geo.size.height / 2)
            }.frame(maxHeight: 334)
            Text(status).etched(palette)
        }
    }

    private func dial(_ size: CGFloat) -> some View {
        let radius = size / 2
        return ZStack {
            MachinedDial(palette: palette, diameter: size, radians: Double(engine.currentTick) * .pi / 30,
                         graduations: 60, showsIndex: false)
                .shadow(color: palette.wheelRimShadow, radius: 7, y: 5)
            ForEach(0..<60, id: \.self) { i in
                let major = i % 5 == 0
                VStack(spacing: 4) {
                    Capsule().fill(major ? palette.wheelTickMajor : palette.wheelTickMinor)
                        .frame(width: major ? 3 : 1, height: major ? size * 0.035 : size * 0.015)
                    if major { Text(String(format: "%02d", i)).font(HardwareType.label) }
                    Spacer()
                }.padding(.top, size * 0.151).rotationEffect(.degrees(Double(engine.currentTick - i) * 6))
            }
            Capsule().fill(palette.hardwareAccent).frame(width: 6, height: 24).offset(y: 12 - radius)
            DialHub().frame(width: size * 0.43, height: size * 0.43)
            Text(String(format: "%02d", engine.currentTick)).font(.system(size: size * 0.2, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(palette.lcdPrimaryDigit)
        }.frame(width: size, height: size).contentShape(Circle())
        .gesture(DragGesture(minimumDistance: 2).onChanged { value in
            let result = tracker.updateDrag(point: value.location, center: CGPoint(x: radius, y: radius), isFineMode: true)
            guard result.minuteStepsDelta != 0 else { return }
            let seconds = max(0.001, value.time.timeIntervalSince(lastTick ?? value.time.addingTimeInterval(-0.1)))
            lastTick = value.time
            step(result.minuteStepsDelta, speed: Double(abs(result.minuteStepsDelta)) / seconds)
        }.onEnded { _ in tracker.reset(); lastTick = nil })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Safe dial")
        .accessibilityValue(String(engine.currentTick))
        .accessibilityAdjustableAction { direction in step(direction == .increment ? 1 : -1, speed: 10) }
    }

    private func step(_ amount: Int, speed: Double) {
        let events = engine.step(deltaTicks: amount, ticksPerSecond: speed)
        let tactile = TactileEngine.shared
        var near = false
        for event in events {
            switch event {
            case .tumblerLocked:
                tactile.play(try HapticEventLibrary.safeTumblerLockKaChunk())
                Task { await ProceduralAudioEngine.shared.play(.tumblerLockKaChunk) }
                status = "LOCKED · REVERSE DIRECTION"
            case .approachingGate: near = true; status = "SLOW DOWN"
            case .overshootReset, .wrongDirectionReset:
                tactile.play(try HapticEventLibrary.safeTumblerOvershootReset())
                status = "RESET · FOLLOW THE ARROW"
            case .solved: solved()
            case .tickMoved: break
            }
        }
        if !events.isEmpty && !engine.isSolved {
            tactile.play(try HapticEventLibrary.safeTumblerPass(nearGate: near))
            Task { await ProceduralAudioEngine.shared.play(.rotaryFineTick) }
        }
    }
}
