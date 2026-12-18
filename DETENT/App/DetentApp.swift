import SwiftUI

@main
struct DetentApp: App {
    var body: some Scene {
        WindowGroup {
            Text("DETENT")
                .font(.system(.largeTitle, design: .monospaced, weight: .bold))
                .tracking(4)
                .accessibilityIdentifier("console.identity")
        }
    }
}
