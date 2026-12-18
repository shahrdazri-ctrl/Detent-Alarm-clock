import SwiftData
import Foundation

@MainActor final class AppDependencies {
    let container: ModelContainer
    let router = AppRouter()
    let audio = ProceduralAudioEngine.shared
    let tactile = TactileEngine.shared
    let arguments: [String]
    let testing: Bool
    let scheduler: any AlarmSchedulingProtocol
    let store: AppGroupStore
    var wakeChecks: WakeCheckCoordinator { .init(scheduler: scheduler, store: store, notifications: !testing) }

    init(arguments: [String] = ProcessInfo.processInfo.arguments) throws {
        self.arguments = arguments
        testing = arguments.contains(AppConstants.LaunchArgument.uiTestMode)
        if testing {
            scheduler = MockAlarmScheduler()
            store = AppGroupStore(suiteName: UUID().uuidString)
        } else {
            scheduler = AlarmKitManager.shared
            store = .shared
        }
        container = try DataController.makeContainer(inMemory: testing || NSClassFromString("XCTestCase") != nil,
                                                     arguments: arguments)
    }
}
