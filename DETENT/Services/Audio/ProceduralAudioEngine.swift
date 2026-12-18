import AVFAudio
import OSLog

actor ProceduralAudioEngine {
    static let shared = ProceduralAudioEngine()
    private let logger = Logger(subsystem: AppConstants.mainBundleID, category: "Audio")
    private let engine = AVAudioEngine()
    private var session = AudioSessionCoordinator()
    private let noise = WindDownDSPStateBox()
    private var buffers: [Effect: AVAudioPCMBuffer] = [:]
    private var voices: [(AVAudioPlayerNode, AVAudioUnitVarispeed)] = []
    private var cursor = 0
    private var timer: Task<Void, Never>?
    private var idle: Task<Void, Never>?
    private var alarm: AVAudioPlayer?
    private var preview: AVAudioPlayer?
    private var soundFXEnabled = true
    enum Failure: Error { case missingTone, cannotPlay, alarmInProgress }

    enum Effect: CaseIterable, Sendable {
        case rotaryTick, rotaryFineTick, rockerClackUp, rockerClackDown
        case tumblerLockKaChunk, breakerSnap, breakerReject, disarmVictoryChord

        // Each mode is a damped sinusoid described by delay, frequency, Q and amplitude.
        var recipe: (Double, [(Double, Double, Double, Double)]) {
            switch self {
            case .rotaryTick: (0.011, [(0,1850,6,0.66), (0,420,3,0.32)])
            case .rotaryFineTick: (0.007, [(0,2600,7,0.4)])
            case .rockerClackUp: (0.06, [(0,920,8,0.64), (0.018,380,7,0.73), (0.018,2100,8,0.26)])
            case .rockerClackDown: (0.06, [(0,760,7,0.53), (0.016,310,7,0.63)])
            case .tumblerLockKaChunk: (0.12, [(0,1450,22,0.62), (0.024,195,9,0.94)])
            case .breakerSnap: (0.04, [(0,620,9,0.87)])
            case .breakerReject: (0.16, [(0,240,12,0.78), (0.055,240,10,0.57)])
            case .disarmVictoryChord: (0.65, [(0,523.25,218,0.4), (0.045,784,315,0.33), (0.09,1174.66,408,0.27)])
            }
        }

        func render(format: AVAudioFormat) -> AVAudioPCMBuffer? {
            let (duration, modes) = recipe
            let frames = AVAudioFrameCount(duration * format.sampleRate)
            guard let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
                  let samples = pcm.floatChannelData?[0] else { return nil }
            pcm.frameLength = frames
            for i in 0..<Int(frames) {
                let t = Double(i) / format.sampleRate
                var sample = 0.0
                for (delay, hz, q, gain) in modes where t >= delay {
                    let phase = Double.pi * hz * (t - delay)
                    sample += gain * sin(2 * phase) * exp(-phase / q)
                }
                samples[i] = Float(sample * min(1, (duration - t) * 1000))
            }
            return pcm
        }
    }

    func prepare() {
        guard voices.isEmpty, let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1) else { return }
        for effect in Effect.allCases { buffers[effect] = effect.render(format: format) }
        for _ in 0..<4 {
            let player = AVAudioPlayerNode()
            let speed = AVAudioUnitVarispeed()
            engine.attach(player)
            engine.attach(speed)
            engine.connect(player, to: speed, format: format)
            engine.connect(speed, to: engine.mainMixerNode, format: format)
            voices.append((player, speed))
        }
        let box = noise
        let node = AVAudioSourceNode(format: format) { @Sendable _, _, count, output in
            guard let samples = output.pointee.mBuffers.mData?.assumingMemoryBound(to: Float.self) else { return -50 }
            box.renderFrames(into: samples, count: Int(count), sampleRate: 48000)
            return 0
        }
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.prepare()
    }

    func setSoundFXEnabled(_ enabled: Bool) { soundFXEnabled = enabled }

    func playRotaryTick(velocity: Float, isFine: Bool) {
        play(isFine ? .rotaryFineTick : .rotaryTick, velocity: velocity)
    }

    func play(_ effect: Effect, velocity: Float = 0.5) {
        guard soundFXEnabled else { return }
        prepare()
        guard let pcm = buffers[effect], !voices.isEmpty else { return }
        do {
            if session.mode == nil { try session.activate(.mechanical) }
            if !engine.isRunning { try engine.start() }
            let (voice, speed) = voices[cursor]
            cursor = (cursor + 1) % voices.count
            let v = max(0, min(velocity, 1))
            speed.rate = effect == .rotaryTick ? 0.92 + v * 0.16 : 1
            voice.volume = effect == .rotaryTick ? 0.35 + v * 0.50 : 1
            voice.scheduleBuffer(pcm, completionHandler: nil)
            if !voice.isPlaying { voice.play() }
            if session.mode == .mechanical { scheduleIdle(after: 2) }
        } catch { logger.error("Effect playback failed \(error.localizedDescription)") }
    }

    private func scheduleIdle(after seconds: Double) {
        idle?.cancel()
        idle = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled { await self?.releaseMechanical() }
        }
    }

    private func releaseMechanical() {
        guard session.mode == .mechanical else { return }
        if preview?.isPlaying == true { scheduleIdle(after: 1); return }
        shutdown()
    }

    private func shutdown() {
        timer?.cancel()
        timer = nil
        idle?.cancel()
        preview?.stop()
        preview = nil
        for (voice, _) in voices { voice.stop() }
        engine.stop()
        noise.updateParameters { $0 = WindDownDSPParameters() }
        do { try session.deactivate() } catch { logger.error("Session release failed \(error.localizedDescription)") }
    }

    func setMix(brown: Float, rain: Float, fan: Float) {
        noise.updateParameters {
            $0.brownGain = min(1, max(0, brown))
            $0.rainGain = min(1, max(0, rain))
            $0.fanGain = min(1, max(0, fan))
        }
    }

    static func fade(remaining: Double, duration: Double) -> Float {
        guard duration > 0 else { return 0 }
        return Float(pow(min(1, max(0, remaining / (duration * 0.2))), 1.8))
    }

    func startWindDown(duration: Double, brown: Float, rain: Float, fan: Float) throws {
        guard alarm == nil else { throw Failure.alarmInProgress }
        prepare()
        timer?.cancel()
        preview?.stop()
        try session.activate(.windDown)
        setMix(brown: brown, rain: rain, fan: fan)
        noise.updateParameters { $0.masterGain = 1 }
        do { if !engine.isRunning { try engine.start() } }
        catch { shutdown(); throw error }
        let deadline = ContinuousClock.now.advanced(by: .seconds(duration))
        timer = Task { [weak self] in
            while !Task.isCancelled {
                let diff = ContinuousClock.now.duration(to: deadline).components
                let left = Double(diff.seconds) + Double(diff.attoseconds) / 1e18
                guard let self, await self.advanceFade(remaining: left, duration: duration) else { return }
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    private func advanceFade(remaining: Double, duration: Double) -> Bool {
        guard !Task.isCancelled, session.mode == .windDown else { return false }
        noise.updateParameters { $0.masterGain = Self.fade(remaining: remaining, duration: duration) }
        if remaining <= 0 { stopWindDown(); return false }
        return true
    }

    func fadeWindDown() {
        guard session.mode == .windDown else { return }
        timer?.cancel()
        timer = Task { [weak self] in
            for i in stride(from: 19, through: 0, by: -1) {
                guard !Task.isCancelled, let self else { return }
                guard await self.advanceFade(remaining: Double(i) / 20, duration: 5) else { return }
                do { try await Task.sleep(for: .milliseconds(50)) } catch { return }
            }
        }
    }

    func stopWindDown() {
        if session.mode == .windDown { shutdown() }
    }

    private func player(for tone: AlarmTone) throws -> AVAudioPlayer {
        guard let url = Bundle.main.url(forResource: tone.rawValue, withExtension: "caf") else { throw Failure.missingTone }
        return try AVAudioPlayer(contentsOf: url)
    }

    func previewTone(_ tone: AlarmTone, volume: Float = 1) throws {
        guard alarm == nil else { throw Failure.alarmInProgress }
        let player = try player(for: tone)
        preview?.stop()
        if session.mode == nil { try session.activate(.mechanical) }
        player.volume = volume
        preview = player
        scheduleIdle(after: player.duration + 0.2)
        guard player.play() else { throw Failure.cannotPlay }
    }

    func stopPreview() { preview?.stop(); preview = nil }

    func startHandoverAlarmLoop(tone: AlarmTone) throws {
        guard alarm?.isPlaying != true else { return }
        let player = try player(for: tone)
        stopWindDown()
        stopPreview()
        try session.activate(.alarm)
        player.numberOfLoops = -1
        player.volume = 0.45
        guard player.play() else { shutdown(); throw Failure.cannotPlay }
        alarm = player
        player.setVolume(1, fadeDuration: 12)
    }

    func stopHandoverAlarmLoop() {
        guard let alarm else { return }
        alarm.stop()
        self.alarm = nil
        shutdown()
    }
}
