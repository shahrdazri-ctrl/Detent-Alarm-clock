@MainActor struct EntitlementGate {
    let state: ProEntitlementState
    var isPro: Bool { state.isPro }
    func canAddAlarm(currentAlarmCount: Int) -> Bool { isPro || currentAlarmCount < AppConstants.freeAlarmLimit }
    func allows(_ theme: HardwareTheme) -> Bool { isPro || !theme.isPro }
    func allows(_ tone: AlarmTone) -> Bool { isPro || !tone.isPro }
    func allows(_ type: DisarmType) -> Bool { isPro || !type.isPro }
    func banner(streak: Int, dismissed: Bool) -> Bool {
        !isPro && !dismissed && streak >= AppConstants.dayThreeUpgradeBannerStreak
    }
}
