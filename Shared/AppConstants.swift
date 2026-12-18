import Foundation

public enum AppConstants: Sendable {
    // MARK: - Swap these 3 values to your Apple Developer Organization before App Store upload
    public static let bundleIDPrefix = "com.detentapp"
    public static let appGroupID = "group.com.detentapp.detent"
    public static let iCloudContainerID = "iCloud.com.detentapp.detent"

    public static let mainBundleID = "\(bundleIDPrefix).detent"
    public static let widgetBundleID = "\(bundleIDPrefix).detent.widgets"

    // MARK: - StoreKit 2 Product Identifiers (must match Config/Detent.storekit & App Store Connect)
    public enum ProductID: Sendable {
        public static let annual = "com.detentapp.detent.pro.annual"
        public static let monthly = "com.detentapp.detent.pro.monthly"
        public static let lifetime = "com.detentapp.detent.pro.lifetime"
        public static let all: [String] = [annual, monthly, lifetime]
    }

    // MARK: - Deterministic AlarmKit UUID Namespaces
    // ASCII "DETN" = 0x4445544E; WakeCheck uses "DETW" = 0x44455457
    // Allows O(1) classification of any AlarmKit UUID reported by the OS without a lookup table.
    public static let primaryAlarmUUIDPrefix = "4445544E-0000-4000-8000-"
    public static let wakeCheckUUIDPrefix    = "44455457-0000-4000-8000-"

    // Bump whenever AlarmKit button labels, AppIntents, or presentation layouts change
    public static let alarmPresentationVersion: Int = 1

    // MARK: - Shared App Group Keys
    public enum SharedKey: Sendable {
        public static let snapshotJSON = "detent.shared.snapshot.v1"
        public static let pendingDisarmAlarmID = "detent.shared.pendingDisarmAlarmID"
        public static let pendingDisarmRequiresAudioHandover = "detent.shared.requiresAudioHandover"
        public static let pendingDisarmFiredAt = "detent.shared.pendingDisarmFiredAt"
        public static let pendingWakeCheckAlarmID = "detent.shared.pendingWakeCheckAlarmID"
        public static let pendingWakeCheckDeadline = "detent.shared.pendingWakeCheckDeadline"
        public static let cachedProEntitlement = "detent.shared.cachedProEntitlement"
        public static let cachedEntitlementTimestamp = "detent.shared.cachedEntitlementTimestamp"
    }

    // MARK: - Deep Link Scheme (detent://...)
    public enum DeepLink: Sendable {
        public static let scheme = "detent"
        public static let disarmHost = "disarm"
        public static let wakeCheckHost = "wakecheck"
        public static let consoleHost = "console"
        public static let windDownHost = "winddown"
        public static let telemetryHost = "telemetry"
    }

    // MARK: - Deterministic XCUITest Launch Arguments (Active in DEBUG & UITest runs)
    public enum LaunchArgument: Sendable {
        public static let uiTestMode = "-UITEST_MODE"
        public static let skipOnboarding = "-UITEST_SKIP_ONBOARDING"
        public static let forceOnboarding = "-UITEST_FORCE_ONBOARDING"
        public static let proUnlocked = "-UITEST_PRO_UNLOCKED"
        public static let seedHistory = "-UITEST_SEED_HISTORY"
        public static let forcePaywall = "-UITEST_FORCE_PAYWALL"
        public static let forceWindDown = "-UITEST_FORCE_WINDDOWN"
        public static let forceNightstand = "-UITEST_FORCE_NIGHTSTAND"
        public static let forceTelemetry = "-UITEST_FORCE_TELEMETRY"
        public static let forceSettings = "-UITEST_FORCE_SETTINGS"
        public static let forceVictory = "-UITEST_FORCE_VICTORY"
        public static let forceWakeCheck = "-UITEST_FORCE_WAKECHECK"
        public static let forceDisarmPrefix = "-UITEST_DISARM="   // safecracker | breaker | dualhold
        public static let forceThemePrefix = "-UITEST_THEME="     // chalk | graphite | amber | op1
    }

    // MARK: - Conversion & Retention Constants
    public static let freeAlarmLimit: Int = 1
    public static let windDownFreePreviewSeconds: Int = 15
    public static let emergencyOverrideHoldSeconds: TimeInterval = 12.0
    public static let wakeCheckDelaySeconds: TimeInterval = 300.0      // 5 minutes post-disarm
    public static let wakeCheckConfirmWindowSeconds: TimeInterval = 90.0
    public static let reviewPromptTargetCleanWakes: Int = 2
    public static let dayThreeUpgradeBannerStreak: Int = 3
}
