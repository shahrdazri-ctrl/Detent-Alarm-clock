import SwiftUI
import StoreKit

struct Victory {
    let entry: WakeLogEntry
    let practice: Bool
}


@MainActor struct MorningVictoryView: View {
    let model: ConsoleViewModel
    let victory: Victory
    @Environment(\.requestReview) private var requestReview
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var stamped = false

    var body: some View {
        let p = model.palette
        let entry = victory.entry
        let duration = String(format: "%.1fs", entry.disarmDurationSeconds)
        let streak = model.streaks.currentStreak
        VStack(spacing: 22) {
            DetentMark(palette: p)
            Text(victory.practice ? "PRACTICE COMPLETE" : "MORNING REPORT").etched(p)
            VStack(spacing: 0) {
                Horizon(palette: p, hour: 7)
                    .frame(minHeight: 100, maxHeight: 204)
                HStack {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(p.hardwareAccent)
                    Text("Awake at")
                    Text(entry.disarmedAt, style: .time)
                }
                .font(.title.bold().monospacedDigit()).lineLimit(1).minimumScaleFactor(0.68)
                .foregroundStyle(p.lcdPrimaryDigit).padding(.bottom, 22)
                .scaleEffect(stamped || reduced ? 1 : 1.18).opacity(stamped ? 1 : 0)
            }
            .background(p.lcdCavity).clipShape(RoundedRectangle(cornerRadius: 24))
            HStack {
                metric("DISARM TIME", duration)
                metric("FIRST RING", "\(streak) DAYS")
                metric("SNOOZES", String(entry.snoozeCount))
            }
            if let check = model.services.store.pendingWakeCheck(), !victory.practice {
                HStack {
                    Text("5-MIN WAKE CHECK ARMED · CONFIRM AT")
                    Text(check.deadline.addingTimeInterval(-90), style: .time)
                }.font(HardwareType.label).padding(12).background(p.hardwareAccent.opacity(0.18), in: Capsule())
            }
            IndustrialKeycapButton(palette: p, selected: true, action: { model.router.victory = nil }) {
                Text("START MY DAY")
            }.accessibilityIdentifier("victory_dismiss_button")
            ExportCardButton(model: model, title: "SHARE WAKE HISTORY", emphasized: false)
        }.padding(22).frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(p.primaryInk).background(HardwareChassisBackground(palette: p))
            .onAppear {
                withAnimation(reduced ? .easeInOut(duration: 0.16) : .interpolatingSpring(mass: 1.1, stiffness: 280, damping: 18)) {
                    stamped = true
                }
            }
            .task {
                guard !victory.practice, entry.isCleanFirstRing,
                    ReviewPromptCoordinator.evaluateAfterCleanWake(cleanWakeCount: model.streaks.totalCleanWakes,
                        alreadyRequested: model.prefs.hasRequestedReview) else { return }
                do { try await Task.sleep(for: .milliseconds(1400)) } catch { return }
                model.prefs.hasRequestedReview = true
                model.save()
                requestReview()
            }
    }

    private func metric(_ key: String, _ value: String) -> some View {
        VStack(spacing: 8) {
            Text(key).etched(model.palette)
            Text(value).font(.headline.monospacedDigit())
        }.lineLimit(1).minimumScaleFactor(0.62).frame(maxWidth: .infinity)
    }
}
