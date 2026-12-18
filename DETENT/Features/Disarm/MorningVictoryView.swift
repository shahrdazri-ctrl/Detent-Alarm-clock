import SwiftUI
import StoreKit

struct Victory {
    let entry: WakeLogEntry
    let practice: Bool
}

@MainActor enum ReviewPromptCoordinator {
    static func evaluateAfterCleanWake(cleanWakeCount: Int, alreadyRequested: Bool) -> Bool {
        !alreadyRequested && cleanWakeCount == AppConstants.reviewPromptTargetCleanWakes
    }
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
        VStack(spacing: 26) {
            MachinedSpeakerGrille()
            Text(victory.practice ? "PRACTICE COMPLETE" : "DETENT // MORNING TELEMETRY").etched(p)
            HStack {
                Text("AWAKE ·")
                Text(entry.disarmedAt, style: .time)
            }.font(HardwareType.counter).lineLimit(1).minimumScaleFactor(0.65)
                .foregroundStyle(p.accentSecondary).padding(16)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.accentSecondary, lineWidth: 3))
                .scaleEffect(stamped || reduced ? 1 : 1.18).opacity(stamped ? 1 : 0)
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
            ShareLink(item: "DETENT · \(streak) DAY FIRST-RING STREAK · \(duration)") {
                Label("SHARE SPEC-CARD", systemImage: "square.and.arrow.up").font(HardwareType.label)
            }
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
