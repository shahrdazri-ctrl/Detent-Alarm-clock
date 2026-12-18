import SwiftUI

@main
struct DetentApp: App {
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup {
            Text("DETENT")
                .font(.system(.largeTitle, design: .monospaced, weight: .bold))
                .tracking(4)
                .accessibilityIdentifier("console.identity")
                .task { await ProceduralAudioEngine.shared.prepare() }
                .onChange(of: phase, initial: true) { _, state in
                    if state == .active { TactileEngine.shared.prepareIfNeeded() }
                }
        }
    }
}
