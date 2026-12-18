@MainActor enum ReviewPromptCoordinator {
    static func evaluateAfterCleanWake(cleanWakeCount: Int, alreadyRequested: Bool) -> Bool {
        !alreadyRequested && cleanWakeCount == AppConstants.reviewPromptTargetCleanWakes
    }
}
