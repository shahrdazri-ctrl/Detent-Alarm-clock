import SwiftUI

@MainActor struct DayThreeStreakBanner: View {
    let model: ConsoleViewModel
    var body: some View {
        HStack {
            Button("3-DAY FIRST-RING STREAK · EXPLORE PRO") { model.router.upgrade = .dayThreeStreak }
            Spacer()
            Button("Dismiss", systemImage: "xmark") {
                model.prefs.hasDismissedDayThreeBanner = true
                model.save()
            }.labelStyle(.iconOnly)
        }.font(HardwareType.label).foregroundStyle(model.palette.lcdPrimaryDigit).padding()
            .background(model.palette.lcdCavity, in: Capsule()).padding(.horizontal)
    }
}
