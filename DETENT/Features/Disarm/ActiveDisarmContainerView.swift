import SwiftUI
import SwiftData

@MainActor struct ActiveDisarmContainerView: View {
    let model: ConsoleViewModel
    let payload: PendingDisarmPayload?
    let practice: DisarmType?
    @State private var start = Date()
    @State private var pendingStop = false
    @State private var retry: Bool?
    @State private var errorMessage: String?
    @State private var pressedAt: Date?
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var palette: HardwareThemePalette { model.palette }
    private var backup: Bool { payload.map { AlarmUUIDFactory.isWakeCheckUUID($0.alarmID) } ?? false }
    private var slot: AlarmModel {
        model.slots.first { $0.id == payload?.alarmID || AlarmUUIDFactory.makeWakeCheckUUID(forPrimaryID: $0.id) == payload?.alarmID } ?? model.active
    }
    private var kind: DisarmType { practice ?? (backup ? .safeCracker : slot.toDescriptor().disarmType) }
    private var difficulty: DisarmDifficulty { backup ? .light : slot.toDescriptor().difficulty }
    private var seed: UInt64? { model.services.testing ? 42 : nil }

    var body: some View {
        VStack(spacing: 16) {
            status
            Spacer(minLength: 0)
            switch kind {
            case .safeCracker: SafeCrackerDisarmView(palette: palette, difficulty: difficulty, seed: seed, solved: solve)
            case .breakerPanel: BreakerPanelDisarmView(palette: palette, difficulty: difficulty, seed: seed, solved: solve)
            case .dualHold: DualHoldDisarmView(palette: palette, difficulty: difficulty, solved: solve)
            }
            Spacer(minLength: 0)
            if let errorMessage { Text(errorMessage).font(.caption).foregroundStyle(palette.dangerRed) }
            if let retry {
                Button("RETRY STOP") { completeDisarm(usedEmergencyOverride: retry) }
            } else if practice != nil {
                IndustrialKeycapButton(palette: palette, action: { model.router.audition = nil }) { Text("EXIT PRACTICE") }
            } else {
                Text("Hold the bolt for 12s to mute").font(.footnote).foregroundStyle(palette.secondaryInk)
            }
        }.padding(20).foregroundStyle(palette.primaryInk)
        .background(HardwareChassisBackground(palette: palette))
        .interactiveDismissDisabled()
        .task(id: phase) {
            guard let payload, phase == .active, !pendingStop else { return }
            do {
                let alarms = try? await model.services.scheduler.activeSystemAlarms()
                if payload.requiresAudioHandover || alarms?.contains(where: { $0.id == payload.alarmID && $0.state == .alerting }) == true {
                    guard !Task.isCancelled, !pendingStop else { return }
                    try await model.services.audio.startHandoverAlarmLoop(tone: payload.tone ?? slot.toDescriptor().tone)
                }
            } catch { errorMessage = error.localizedDescription }
        }
        .onChange(of: phase) { _, state in if state != .active { pressedAt = nil } }
    }

    private var status: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { time in
            let held = pressedAt.map { time.date.timeIntervalSince($0) } ?? 0
            VStack {
                HStack {
                    HardwareLEDIndicator(isLit: true, color: palette.dangerRed)
                        .opacity(reduced ? 1 : 0.7 + 0.3 * sin(time.date.timeIntervalSinceReferenceDate * 5))
                    VStack(alignment: .leading) {
                        Text(time.date, style: .time).font(.headline.monospacedDigit())
                        Text(practice != nil ? "PRACTICE" : (backup ? "WAKE CHECK" : slot.label)).etched(palette)
                    }
                    Spacer()
                    Text(String(format: "%04.1fs", max(0, time.date.timeIntervalSince(start)))).font(.title3.monospacedDigit())
                    Image(systemName: "hexagon.fill").resizable().scaledToFit().frame(width: 24, height: 24)
                        .overlay(Image(systemName: "minus").foregroundStyle(palette.chassisBase))
                        .opacity(0.72).frame(width: 48, height: 48)
                        .overlay {
                            if held >= 2 {
                                Circle().trim(from: 0, to: min(1, (held - 2) / 10)).stroke(palette.dangerRed, lineWidth: 2)
                            }
                        }
                        .contentShape(Rectangle())
                        .onLongPressGesture(minimumDuration: AppConstants.emergencyOverrideHoldSeconds, maximumDistance: 18) {
                            if phase == .active { completeDisarm(usedEmergencyOverride: true) }
                        } onPressingChanged: { down in pressedAt = down ? .now : nil }
                        .accessibilityLabel("Emergency override. Hold for 12 seconds.")
                        .accessibilityIdentifier("disarm_emergency_bolt")
                }
                Text("HOLD \(max(0, Int(ceil(12 - held))))s TO FORCE MUTE (BREAKS STREAK)")
                    .font(HardwareType.label).foregroundStyle(palette.dangerRed).opacity(held >= 2 ? 1 : 0)
            }
        }
    }

    private func solve() { completeDisarm(usedEmergencyOverride: false) }

    private func completeDisarm(usedEmergencyOverride override: Bool) {
        guard !pendingStop else { return }
        pendingStop = true
        let now = Date()
        let seconds = max(0, now.timeIntervalSince(start))
        Task {
            let router = model.router
            if let payload {
                await model.services.audio.stopHandoverAlarmLoop()
                do { try await model.services.scheduler.stopAlarm(id: payload.alarmID) }
                catch {
                    errorMessage = error.localizedDescription
                    retry = override
                    pendingStop = false
                    return
                }
                model.services.store.clearPendingDisarm(afterSolving: payload)
            }
            model.services.tactile.play(try HapticEventLibrary.disarmSuccessFanfare())
            Task { await model.services.audio.play(.disarmVictoryChord) }
            let entry = WakeLogEntry()
            entry.alarmID = slot.id
            entry.alarmLabel = slot.label
            entry.localDayKey = AlarmScheduleCalculator.dayKey(for: now, calendar: .current)
            entry.scheduledFireDate = payload?.firedAt ?? start
            entry.disarmedAt = now
            entry.disarmDurationSeconds = seconds
            entry.disarmTypeRaw = kind.rawValue
            entry.difficultyRaw = difficulty.rawValue
            entry.usedEmergencyOverride = override
            entry.snoozeCount = router.snoozes[slot.id] ?? 0
            let live = payload != nil && payload?.alarmID != AlarmSync.testID
            if live {
                router.snoozes[slot.id] = nil
                if backup {
                    model.setWakeResult(slot.id, passed: false)
                    entry.passedWakeCheck = false
                    model.services.store.clearPendingWakeCheck()
                } else {
                    if slot.weekdayMaskRaw == 0 { slot.isEnabled = false; slot.updatedAt = now }
                    if slot.wakeCheckEnabled && !override {
                        do { try await model.services.wakeChecks.begin(slot.toDescriptor(), theme: model.theme, now: now) }
                        catch { router.issue = error.localizedDescription }
                    }
                }
                model.context.insert(entry)
                model.history.append(entry.snapshot())
                model.save()
                if entry.isCleanFirstRing { LocalFunnelLogger.log(.cleanWakeLogged) }
            }
            router.audition = nil
            router.pending = nil
            if !override { router.victory = Victory(entry: entry, practice: !live) }
            if live { await router.inspect(model) }
        }
    }
}

extension ConsoleViewModel {
    func setWakeResult(_ id: UUID, passed: Bool) {
        do {
            let logs = try context.fetch(FetchDescriptor<WakeLogEntry>(sortBy: [SortDescriptor(\.disarmedAt, order: .reverse)]))
            logs.first { $0.alarmID == id }?.passedWakeCheck = passed
            history = logs.map { $0.snapshot() }
            save()
        } catch { router.issue = error.localizedDescription }
    }
}
