import SwiftUI

@MainActor struct DayThreeStreakBanner: View {
    let model: ConsoleViewModel
    var body: some View {
        HStack {
            Button("\(model.streaks.currentStreak) DAYS · EXPLORE PRO") { model.router.upgrade = .dayThreeStreak }
            Spacer()
            Button("Dismiss", systemImage: "xmark") {
                model.prefs.hasDismissedDayThreeBanner = true
                model.save()
            }.labelStyle(.iconOnly).frame(width: 44, height: 44)
        }.lineLimit(1).minimumScaleFactor(0.75).font(HardwareType.label).foregroundStyle(model.palette.lcdPrimaryDigit)
            .padding(.horizontal, 14).frame(height: 44)
            .background(model.palette.lcdCavity, in: Capsule())
    }
}
