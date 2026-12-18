import Foundation
import os

/// Pure value-type DSP engine executed strictly on CoreAudio's real-time render thread.
/// ZERO heap allocations, ZERO Swift actor hops, ZERO blocking locks.
public struct WindDownDSPParameters: Sendable {
    public var brownGain: Float = 0.0
    public var rainGain: Float = 0.0
    public var fanGain: Float = 0.0
    public var masterGain: Float = 1.0
    public init() {}
}

public struct WindDownDSPProcessor: Sendable {
    private var rngState: UInt64 = 0x243F_6A88_85A3_08D3
    private var brownState: Float = 0.0
    private var brownLP: Float = 0.0
    private var octave: UInt32 = 0
    private var bands: (Float, Float, Float, Float, Float) = (0, 0, 0, 0, 0)
    private var rainLP: Float = 0.0
    private var dropletEnv: Float = 0.0
    private var dropletPhase: Float = 0.0
    private var dropletFreq: Float = 2200.0
    private var fanLP: Float = 0.0
    private var fanHP: Float = 0.0
    private var fanLFO: Float = 0.0
    private var fanHumPhase: Float = 0.0
    private var breathPhase: Float = 0.0

    public init() {}

    @inline(__always)
    private mutating func nextWhite() -> Float {
        rngState ^= rngState >> 12
        rngState ^= rngState << 25
        rngState ^= rngState >> 27
        let val = rngState &* 0x2545_F491_4F6C_DD1D
        let norm = Float(val >> 40) / Float(1 << 24)
        return norm * 2.0 - 1.0
    }

    @inline(__always)
    public mutating func nextSample(params: WindDownDSPParameters, sampleRate: Float) -> Float {
        let w = nextWhite()
        let dt = 1.0 / max(sampleRate, 8000.0)

        // 1. Warm Brownian Drone + slow 0.08 Hz organic ocean breath
        breathPhase += 2.0 * Float.pi * 0.08 * dt
        if breathPhase > 2.0 * Float.pi { breathPhase -= 2.0 * Float.pi }
        let breath = 1.0 + 0.06 * sinf(breathPhase)
        brownState = (brownState + 0.022 * w) / 1.022
        brownLP += 0.045 * (brownState * 3.2 - brownLP)
        let brownOut = brownLP * breath

        // Five Voss-McCartney octaves updated at successive powers of two.
        octave &+= 1
        switch octave.trailingZeroBitCount {
        case 0: bands.0 = nextWhite()
        case 1: bands.1 = nextWhite()
        case 2: bands.2 = nextWhite()
        case 3: bands.3 = nextWhite()
        case 4: bands.4 = nextWhite()
        default: break
        }
        let pink = (bands.0 + bands.1 + bands.2 + bands.3 + bands.4 + w) / 6
        rainLP += 0.12 * (pink - rainLP)

        if nextWhite() > 0.995 {
            dropletEnv = 0.26
            dropletFreq = 1400.0 + abs(nextWhite()) * 2400.0
        }
        dropletPhase += 2.0 * Float.pi * dropletFreq * dt
        if dropletPhase > 2.0 * Float.pi { dropletPhase -= 2.0 * Float.pi }
        let dropSample = sinf(dropletPhase) * dropletEnv
        dropletEnv *= 0.9982
        let rainOut = rainLP * 1.35 + dropSample

        // 3. Analog Box-Fan Airflow + 4.2 Hz Blade Whoosh + Subtle 60Hz/120Hz Motor Hum
        fanLFO += 2.0 * Float.pi * 4.2 * dt
        if fanLFO > 2.0 * Float.pi { fanLFO -= 2.0 * Float.pi }
        fanHumPhase += 2.0 * Float.pi * 60.0 * dt
        if fanHumPhase > 2.0 * Float.pi { fanHumPhase -= 2.0 * Float.pi }
        fanLP += 0.134 * (pink - fanLP)
        fanHP += 0.0233 * (fanLP - fanHP)
        let airBand = (fanLP - fanHP) * (1.0 + 0.09 * sinf(fanLFO)) * 2.2
        let motorHum = (0.14 * sinf(fanHumPhase) + 0.08 * sinf(2.0 * fanHumPhase))
        let fanOut = airBand + motorHum

        let mixed = (brownOut * params.brownGain + rainOut * params.rainGain + fanOut * params.fanGain) * params.masterGain
        return tanhf(mixed * 0.78)
    }
}

/// Thread-safe parameter box shared between @MainActor UI sliders and CoreAudio render thread
public final class WindDownDSPStateBox: Sendable {
    private let lock = OSAllocatedUnfairLock(initialState: (WindDownDSPParameters(), WindDownDSPProcessor()))

    public init() {}

    public func updateParameters(_ transform: @Sendable (inout WindDownDSPParameters) -> Void) {
        lock.withLockUnchecked { state in
            transform(&state.0)
        }
    }

    public func renderFrames(into buffer: UnsafeMutablePointer<Float>, count: Int, sampleRate: Float) {
        let rendered = lock.withLockIfAvailableUnchecked { state in
            let params = state.0
            for i in 0..<count {
                buffer[i] = state.1.nextSample(params: params, sampleRate: sampleRate)
            }
            return true
        }
        if rendered == nil { buffer.update(repeating: 0, count: count) }
    }
}
