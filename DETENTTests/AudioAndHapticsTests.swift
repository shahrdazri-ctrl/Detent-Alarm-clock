import Testing
import CoreHaptics
import AVFAudio
@testable import DETENT

@Suite struct AudioAndHapticsTests {
    @Test func allPatternsConstruct() throws {
        typealias H = HapticEventLibrary
        let patterns = try [
            H.rotaryDetent(velocity: 1, isFine: false), H.rotaryDetent(velocity: 0, isFine: true),
            H.armSwitchResistance(progress: 0.52), H.armSwitchLockClack(), H.armSwitchRelease(),
            H.safeTumblerPass(nearGate: true), H.safeTumblerLockKaChunk(), H.safeTumblerOvershootReset(),
            H.breakerSwitchFlip(), H.breakerSpringReject(), H.ignitionTurbineContinuous(), H.disarmSuccessFanfare()
        ]
        #expect(patterns.count == 12)
        #expect(patterns[10].duration >= 7.5)
    }

    #if DEBUG
    @MainActor @Test func dispatchRespectsPreference() {
        let engine = TactileEngine()
        engine.playRotaryDetent(velocity: 0.7, isFine: false)
        engine.isEnabled = false
        engine.playRotaryDetent(velocity: 1, isFine: true)
        #expect(engine.playedEventLog == 1)
    }
    #endif

    @Test func silenceAndBounds() {
        let box = WindDownDSPStateBox()
        var output = [Float](repeating: 1, count: 48000)
        func render() {
            output.withUnsafeMutableBufferPointer { frames in
                if let base = frames.baseAddress { box.renderFrames(into: base, count: frames.count, sampleRate: 48000) }
            }
        }
        render()
        #expect(output.allSatisfy { $0 == 0 })
        box.updateParameters { $0.brownGain = 1; $0.rainGain = 1; $0.fanGain = 1 }
        render()
        #expect(output.allSatisfy { $0.isFinite && abs($0) <= 1 })
        #expect(output.contains { abs($0) > 0.1 })
        box.updateParameters { $0.masterGain = 0 }
        render()
        #expect(output.allSatisfy { $0 == 0 })
    }

    @Test func fadeEndpoints() {
        #expect(ProceduralAudioEngine.fade(remaining: 3, duration: 15) == 1)
        #expect(ProceduralAudioEngine.fade(remaining: 1.5, duration: 15) < 0.3)
        #expect(ProceduralAudioEngine.fade(remaining: 0, duration: 15) == 0)
    }

    @Test func mechanicalBuffersHaveEnergy() throws {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1))
        for effect in ProceduralAudioEngine.Effect.allCases {
            let pcm = try #require(effect.render(format: format))
            let pointer = try #require(pcm.floatChannelData?[0])
            let samples = UnsafeBufferPointer(start: pointer, count: Int(pcm.frameLength))
            #expect(samples.contains { abs($0) > 0.05 })
            #expect(samples.allSatisfy { $0.isFinite && abs($0) <= 1 })
        }
    }
}
