import Testing
@testable import DETENT

@MainActor @Suite struct EntitlementGateTests {
    let free = EntitlementGate(state: .free)
    let paid = EntitlementGate(state: .proLifetime)
    @Test func slots() {
        #expect(free.canAddAlarm(currentAlarmCount: 0))
        #expect(!free.canAddAlarm(currentAlarmCount: 1))
        #expect(paid.canAddAlarm(currentAlarmCount: 1))
    }
    @Test func catalog() {
        let sub = EntitlementGate(state: .proSubscription(productID: AppConstants.ProductID.annual, expirationDate: nil, isInTrial: true))
        for x in HardwareTheme.allCases { #expect(free.allows(x) == (x == .dieterChalk)); #expect(sub.allows(x)) }
        for x in DisarmType.allCases { #expect(free.allows(x) == (x == .safeCracker)); #expect(sub.allows(x)) }
        for x in AlarmTone.allCases { #expect(free.allows(x) == [AlarmTone.dieterPulse, .warmMarimba].contains(x)); #expect(sub.allows(x)) }
    }
    @Test func banner() {
        #expect(!free.banner(streak: 2, dismissed: false))
        #expect(free.banner(streak: 3, dismissed: false))
        #expect(!free.banner(streak: 3, dismissed: true))
        #expect(!paid.banner(streak: 5, dismissed: false))
    }
    @Test func review() {
        for i in 1...3 {
            #expect(ReviewPromptCoordinator.evaluateAfterCleanWake(cleanWakeCount: i, alreadyRequested: false) == (i == 2))
        }
        #expect(!ReviewPromptCoordinator.evaluateAfterCleanWake(cleanWakeCount: 2, alreadyRequested: true))
    }
}
