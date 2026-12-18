import AVFAudio

struct AudioSessionCoordinator {
    enum Mode { case mechanical, windDown, alarm }
    private(set) var mode: Mode?

    mutating func activate(_ requested: Mode) throws {
        guard mode != requested else { return }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(requested == .mechanical ? .ambient : .playback, mode: .default, options: [])
        try session.setActive(true)
        mode = requested
    }

    mutating func deactivate() throws {
        defer { mode = nil }
        try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
