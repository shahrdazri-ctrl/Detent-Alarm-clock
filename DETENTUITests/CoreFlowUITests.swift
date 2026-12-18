import XCTest

@MainActor final class CoreFlowUITests: XCTestCase {
    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-UITEST_MODE"] + (arguments.contains("-UITEST_FORCE_ONBOARDING") ? [] : ["-UITEST_SKIP_ONBOARDING"]) + arguments
        app.launch()
        return app
    }

    @discardableResult private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        let item = app.descendants(matching: .any)[id].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 10), id)
        return item
    }

    func testOnboardingAllowsFreeBypassToConsole() {
        let app = launch(["-UITEST_FORCE_ONBOARDING"])
        let wheel = element(app, "console_rotary_wheel")
        let start = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.22))
        start.press(forDuration: 0.15, thenDragTo: wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.8)), withVelocity: .slow, thenHoldForDuration: 0.1)
        let next = element(app, "onboarding_step1_continue")
        XCTAssertTrue(next.isEnabled)
        next.tap()
        element(app, "onboarding_skip_preview").tap()
        element(app, "onboarding_enable_alarmkit").tap()
        element(app, "paywall_dismiss_button").tap()
        element(app, "console_arm_switch")
        element(app, "console_rotary_wheel")
    }

    func testPaywallDismissesCleanlyWithoutDarkPatternDelay() {
        let app = launch(["-UITEST_FORCE_PAYWALL"])
        // Measure from presentation. The app may still be loading its store
        // when the launch animation ends, before a button has a screen frame.
        element(app, "paywall_header")
        let close = app.buttons["paywall_dismiss_button"].firstMatch
        XCTAssertTrue(close.exists)
        let frame = close.frame
        XCTAssertTrue(app.frame.contains(frame))
        XCTAssertGreaterThanOrEqual(frame.height, 44)
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: true, timeout: 1))
        close.tap()
        element(app, "console_arm_switch")
    }

    func testConsoleNavigatesToTelemetryAndSettingsAndBack() {
        let app = launch()
        element(app, "console_telemetry_button").tap()
        element(app, "telemetry_grid")
        app.buttons["Done"].tap()
        element(app, "console_settings_button").tap()
        element(app, "theme_chalk")
        app.buttons["Done"].tap()
        element(app, "console_arm_switch")
    }

    func testFreeUserHittingSecondSlotOpensPaywall() {
        let app = launch()
        element(app, "console_add_slot").tap()
        element(app, "paywall_cta_button")
    }
}
