import XCTest

final class BootstrapUITests: XCTestCase {
    @MainActor func testLaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITEST_MODE", "-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        let controls = app.descendants(matching: .any)
        for name in ["console_arm_switch", "console_rotary_wheel", "console_dock_button",
                     "console_telemetry_button", "console_settings_button", "console_lcd_time", "console_add_slot"] {
            let control = controls[name].firstMatch
            XCTAssertTrue(control.waitForExistence(timeout: 8), name)
            XCTAssertTrue(app.frame.contains(control.frame), name)
        }
        app.buttons["console_add_slot"].tap()
        XCTAssertTrue(controls["alarm_slot_2"].waitForExistence(timeout: 4))
        app.buttons["console_config_tone"].tap()
        XCTAssertTrue(controls["alarm_label"].waitForExistence(timeout: 5))
    }
}
