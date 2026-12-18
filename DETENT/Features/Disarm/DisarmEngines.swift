import Foundation

/// Deterministic SplitMix64 PRNG enabling 100% reproducible unit tests for all disarm puzzles
public struct DetentSeededRNG: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

// MARK: - 1. Safe-Cracker Rotary Combination Engine
public enum DialRotationDirection: Int, Sendable, Equatable {
    case clockwise = 1
    case counterClockwise = -1

    public var label: String {
        self == .clockwise ? "TURN RIGHT ↻" : "TURN LEFT ↺"
    }
}

public enum SafeCrackerEvent: Sendable, Equatable {
    case tickMoved(currentTick: Int)
    case approachingGate(distance: Int)
    case tumblerLocked(index: Int)
    case wrongDirectionReset
    case overshootReset
    case solved
}

public struct SafeCrackerEngine: Sendable, Equatable {
    public let difficulty: DisarmDifficulty
    public let targets: [Int]               // 0...59
    public let directions: [DialRotationDirection]
    public private(set) var currentTick: Int = 0
    public private(set) var lockedCount: Int = 0
    public private(set) var isSolved: Bool = false

    private var ticksTraveledSinceLastLock: Int = 0
    private var consecutiveWrongTicks: Int = 0
    private var enteredActiveGate: Bool = false
    private var ticksPastGate: Int = 0

    public init(difficulty: DisarmDifficulty, seed: UInt64? = nil) {
        self.difficulty = difficulty
        var rng = DetentSeededRNG(seed: seed ?? UInt64.random(in: 1...UInt64.max))
        let count = difficulty.safeTumblerCount
        var generatedTargets: [Int] = []
        var generatedDirections: [DialRotationDirection] = []
        var anchor = 0

        for idx in 0..<count {
            let dir: DialRotationDirection = (idx % 2 == 0) ? .clockwise : .counterClockwise
            // Travel strictly 15...42 ticks in the required direction so targets always satisfy >= 12 tick separation
            let travel = Int(rng.next() % 28) + 15
            let target = (anchor + dir.rawValue * travel + 600) % 60
            generatedTargets.append(target)
            generatedDirections.append(dir)
            anchor = target
        }

        self.targets = generatedTargets
        self.directions = generatedDirections
    }

    public var activeTarget: Int? {
        lockedCount < targets.count ? targets[lockedCount] : nil
    }

    public var activeDirection: DialRotationDirection? {
        lockedCount < directions.count ? directions[lockedCount] : nil
    }

    public mutating func step(deltaTicks: Int, ticksPerSecond: Double = 10.0) -> [SafeCrackerEvent] {
        guard !isSolved, deltaTicks != 0, let target = activeTarget, let requiredDir = activeDirection else {
            return []
        }

        let stepSign = deltaTicks > 0 ? 1 : -1
        let steps = abs(deltaTicks)
        var events: [SafeCrackerEvent] = []

        for _ in 0..<steps {
            guard !isSolved else { break }
            currentTick = (currentTick + stepSign + 60) % 60
            events.append(.tickMoved(currentTick: currentTick))

            if stepSign == requiredDir.rawValue {
                ticksTraveledSinceLastLock += 1
                consecutiveWrongTicks = 0
            } else {
                consecutiveWrongTicks += 1
                if ticksTraveledSinceLastLock >= 5 && consecutiveWrongTicks >= 4 {
                    ticksTraveledSinceLastLock = 0
                    consecutiveWrongTicks = 0
                    enteredActiveGate = false
                    ticksPastGate = 0
                    events.append(.wrongDirectionReset)
                    continue
                }
            }

            let dist = min((currentTick - target + 60) % 60, (target - currentTick + 60) % 60)
            let tolerance = difficulty.safeToleranceTicks

            if ticksTraveledSinceLastLock >= 6 {
                if dist <= tolerance {
                    // Reject blind hyper-speed spin cheesing (>25 ticks/sec skips past gate)
                    if ticksPerSecond <= 25.0 {
                        let lockedIdx = lockedCount
                        lockedCount += 1
                        ticksTraveledSinceLastLock = 0
                        consecutiveWrongTicks = 0
                        enteredActiveGate = false
                        ticksPastGate = 0
                        events.append(.tumblerLocked(index: lockedIdx))
                        if lockedCount >= targets.count {
                            isSolved = true
                            events.append(.solved)
                        }
                        break
                    } else {
                        enteredActiveGate = true
                    }
                } else if enteredActiveGate {
                    ticksPastGate += 1
                    if ticksPastGate >= 5 {
                        enteredActiveGate = false
                        ticksPastGate = 0
                        ticksTraveledSinceLastLock = 0
                        events.append(.overshootReset)
                    }
                } else if dist <= 3 {
                    events.append(.approachingGate(distance: dist))
                }
            }
        }
        return events
    }
}

// MARK: - 2. 4-Switch Circuit Breaker Panel Engine
public enum BreakerEvent: Sendable, Equatable {
    case stepAccepted(stepIndex: Int, switchIndex: Int)
    case sequenceRejected(attemptedSwitch: Int)
    case solved
}

public struct BreakerPanelEngine: Sendable, Equatable {
    public let difficulty: DisarmDifficulty
    public let sequence: [Int]      // Values in 0...3, no adjacent duplicates
    public private(set) var currentStep: Int = 0
    public private(set) var latchedSwitches: Set<Int> = []
    public private(set) var isSolved: Bool = false

    public init(difficulty: DisarmDifficulty, seed: UInt64? = nil) {
        self.difficulty = difficulty
        var rng = DetentSeededRNG(seed: seed ?? UInt64.random(in: 1...UInt64.max))
        let len = difficulty.breakerSequenceLength
        var seq: [Int] = []
        seq.reserveCapacity(len)
        for _ in 0..<len {
            var candidate = Int(rng.next() % 4)
            if let last = seq.last, candidate == last {
                candidate = (candidate + 1 + Int(rng.next() % 3)) % 4
            }
            seq.append(candidate)
        }
        self.sequence = seq
    }

    public var expectedSwitchIndex: Int? {
        currentStep < sequence.count ? sequence[currentStep] : nil
    }

    public mutating func flipBreaker(index: Int) -> BreakerEvent {
        guard !isSolved, let expected = expectedSwitchIndex else { return .solved }
        if index == expected {
            let acceptedStep = currentStep
            currentStep += 1
            latchedSwitches.insert(index)
            if currentStep >= sequence.count {
                isSolved = true
                return .solved
            }
            return .stepAccepted(stepIndex: acceptedStep, switchIndex: index)
        } else {
            currentStep = 0
            latchedSwitches.removeAll()
            return .sequenceRejected(attemptedSwitch: index)
        }
    }
}

// MARK: - 3. Dual-Thumb Simultaneous Ignition Turbine Engine
public enum DualHoldPhase: Sendable, Equatable {
    case idle
    case waitingSecondThumb
    case charging
    case decaying
    case solved
}

public struct DualHoldEngine: Sendable, Equatable {
    public let difficulty: DisarmDifficulty
    public let requiredSeconds: TimeInterval
    public private(set) var elapsedHeldSeconds: TimeInterval = 0
    public private(set) var phase: DualHoldPhase = .idle
    public private(set) var isSolved: Bool = false

    public init(difficulty: DisarmDifficulty) {
        self.difficulty = difficulty
        self.requiredSeconds = difficulty.dualHoldRequiredSeconds
    }

    public var progress: Double {
        guard requiredSeconds > 0 else { return 1.0 }
        return min(1.0, max(0.0, elapsedHeldSeconds / requiredSeconds))
    }

    public mutating func tick(leftPressed: Bool, rightPressed: Bool, dt: TimeInterval) -> DualHoldPhase {
        guard !isSolved else {
            phase = .solved
            return .solved
        }
        guard dt > 0, dt.isFinite else { return phase }

        if leftPressed && rightPressed {
            elapsedHeldSeconds = min(requiredSeconds, elapsedHeldSeconds + dt)
            if elapsedHeldSeconds >= requiredSeconds {
                isSolved = true
                phase = .solved
            } else {
                phase = .charging
            }
        } else {
            if elapsedHeldSeconds > 0 {
                elapsedHeldSeconds = max(0, elapsedHeldSeconds - dt * 2.5)
                phase = (leftPressed || rightPressed) ? .waitingSecondThumb : .decaying
            } else {
                phase = (leftPressed || rightPressed) ? .waitingSecondThumb : .idle
            }
        }
        return phase
    }
}
