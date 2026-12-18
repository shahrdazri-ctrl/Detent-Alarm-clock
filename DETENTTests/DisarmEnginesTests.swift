import Testing
@testable import DETENT

@Suite struct DisarmEnginesTests {
    @Test func testSafeCrackerTargetGenerationRespectsMinSeparation() {
        for level in DisarmDifficulty.allCases {
            for seed in 1...100 {
                let safe = SafeCrackerEngine(difficulty: level, seed: UInt64(seed))
                #expect(safe.targets.count == level.safeTumblerCount)
                var anchor = 0
                for (i, target) in safe.targets.enumerated() {
                    let direction = safe.directions[i].rawValue
                    #expect(direction == (i % 2 == 0 ? 1 : -1))
                    #expect(((target - anchor) * direction + 60) % 60 >= 12)
                    anchor = target
                }
            }
        }
    }

    @Test func testSafeCrackerCompletesCleanlyInStandardDifficulty() {
        var safe = SafeCrackerEngine(difficulty: .standard, seed: 42)
        for i in 0..<3 {
            let events = safe.step(deltaTicks: 60 * safe.directions[i].rawValue)
            #expect(events.contains(.approachingGate(distance: 3)))
            #expect(events.contains(.tumblerLocked(index: i)))
            #expect(events.contains(.solved) == (i == 2))
        }
        #expect(safe.isSolved)
    }

    @Test func testSafeCrackerWrongDirectionResetsActiveTumbler() {
        var safe = SafeCrackerEngine(difficulty: .standard, seed: 42)
        _ = safe.step(deltaTicks: 8)
        let events = safe.step(deltaTicks: -5)
        #expect(events.contains(.wrongDirectionReset))
        #expect(safe.lockedCount == 0)
    }
    @Test func testSafeCrackerMinorThumbTremorDoesNotReset() {
        var safe = SafeCrackerEngine(difficulty: .standard, seed: 42)
        _ = safe.step(deltaTicks: 8)
        let events = safe.step(deltaTicks: -2)
        #expect(!events.contains(.wrongDirectionReset))
    }
    @Test func testSafeCrackerRequiresMinimumTravelBeforeLocking() {
        var safe = SafeCrackerEngine(difficulty: .light, seed: 42)
        let move = safe.targets[0] - 60
        _ = safe.step(deltaTicks: move)
        _ = safe.step(deltaTicks: 1)
        #expect(safe.lockedCount == 0)
    }
    @Test func testSafeCrackerOvershootFastSpinDoesNotCheeseLock() {
        var safe = SafeCrackerEngine(difficulty: .heavy, seed: 1337)
        let events = safe.step(deltaTicks: 60, ticksPerSecond: 55)
        #expect(events.contains(.overshootReset))
        #expect(safe.lockedCount == 0)
    }
    @Test func testBreakerPanelSequenceHasNoAdjacentDuplicates() {
        for level in DisarmDifficulty.allCases {
            for seed in 1...100 {
                let s = BreakerPanelEngine(difficulty: level, seed: UInt64(seed)).sequence
                #expect(s.count == level.breakerSequenceLength)
                #expect(s.allSatisfy { (0...3).contains($0) })
                #expect(zip(s, s.dropFirst()).allSatisfy { $0 != $1 })
            }
        }
    }
    @Test func testBreakerPanelAcceptsCorrectSequenceToSolved() {
        var panel = BreakerPanelEngine(difficulty: .standard, seed: 42)
        for (i, index) in panel.sequence.enumerated() {
            let result = panel.flipBreaker(index: index)
            #expect(result == (i == 4 ? .solved : .stepAccepted(stepIndex: i, switchIndex: index)))
        }
        #expect(panel.isSolved)
    }
    @Test func testBreakerPanelWrongSwitchResetsAllStepsToZero() {
        var panel = BreakerPanelEngine(difficulty: .heavy, seed: 1337)
        for i in panel.sequence.prefix(2) { _ = panel.flipBreaker(index: i) }
        let wrong = (panel.sequence[2] + 1) % 4
        let event = panel.flipBreaker(index: wrong)
        #expect(event == .sequenceRejected(attemptedSwitch: wrong))
        #expect(panel.currentStep == 0 && panel.latchedSwitches.isEmpty)
    }
    @Test func testDualHoldRequiresBothThumbsSimultaneously() {
        var engine = DualHoldEngine(difficulty: .standard)
        let phase = engine.tick(leftPressed: true, rightPressed: false, dt: 5)
        #expect(phase == .waitingSecondThumb)
        #expect(engine.progress == 0 && !engine.isSolved)
    }
    @Test func testDualHoldReachesSolvedAtExactDifficultyDuration() {
        for level in DisarmDifficulty.allCases {
            var engine = DualHoldEngine(difficulty: level)
            let phase = engine.tick(leftPressed: true, rightPressed: true, dt: level.dualHoldRequiredSeconds)
            #expect(phase == .solved && engine.isSolved)
        }
    }
    @Test func testDualHoldRapidlyDecaysWhenOneThumbLifts() {
        var engine = DualHoldEngine(difficulty: .standard)
        _ = engine.tick(leftPressed: true, rightPressed: true, dt: 3)
        _ = engine.tick(leftPressed: false, rightPressed: true, dt: 0.6)
        #expect(engine.progress == 0.3)
    }
    @Test func testDualHoldZeroDurationDeltaSafe() {
        var engine = DualHoldEngine(difficulty: .standard)
        for dt in [0, -1, Double.nan] { _ = engine.tick(leftPressed: true, rightPressed: true, dt: dt) }
        #expect(engine.progress == 0)
    }
    @Test func testDisarmDifficultyMetricsMatchSpec() {
        let levels = DisarmDifficulty.allCases
        #expect(levels.map(\.safeTumblerCount) == [2,3,4])
        #expect(levels.map(\.safeToleranceTicks) == [2,1,1])
        #expect(levels.map(\.breakerSequenceLength) == [4,5,6])
        #expect(levels.map(\.dualHoldRequiredSeconds) == [3,5,7.5])
    }
}
