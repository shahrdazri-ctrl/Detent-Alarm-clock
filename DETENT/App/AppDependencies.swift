import SwiftData
import Foundation

@MainActor final class AppDependencies {
    let container: ModelContainer
    let router = AppRouter()
    let audio = ProceduralAudioEngine.shared
    let tactile = TactileEngine.shared
    let arguments: [String]
    let testing: Bool

    init(arguments: [String] = ProcessInfo.processInfo.arguments) throws {
        self.arguments = arguments
        testing = arguments.contains(AppConstants.LaunchArgument.uiTestMode)
        container = try DataController.makeContainer(inMemory: testing || NSClassFromString("XCTestCase") != nil,
                                                     arguments: arguments)
    }
}
