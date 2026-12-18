import XCTest
import UIKit

@MainActor
final class VisualAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func captureScreen(
        named name: String,
        arguments: [String],
        orientation: UIDeviceOrientation = .portrait,
        expectedIdentifier: String? = nil
    ) {
        XCUIDevice.shared.orientation = orientation
        let app = XCUIApplication()
        app.launchArguments = ["-UITEST_MODE"] + arguments
        app.launch()
        if orientation == .landscapeLeft {
            XCUIDevice.shared.orientation = .landscapeLeft
            let deadline = Date().addingTimeInterval(10)
            while app.frame.width < app.frame.height && Date() < deadline {
                RunLoop.current.run(until: Date().addingTimeInterval(0.2))
            }
            XCTAssertGreaterThan(app.frame.width, app.frame.height)
        }

        if let expectedIdentifier {
            let target = app.descendants(matching: .any)[expectedIdentifier]
            XCTAssertTrue(target.waitForExistence(timeout: 6.0), "Expected element '\(expectedIdentifier)' missing on screen '\(name)'")
        } else {
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 6.0))
        }

        // Brief settle allowing spring & Metal initial render frame
        Thread.sleep(forTimeInterval: 0.45)

        // XCUIApplication can crop the portrait framebuffer to the landscape
        // app rect. Capture every pixel first, then normalize device rotation.
        var image = XCUIScreen.main.screenshot().image
        if orientation == .landscapeLeft, let pixels = image.cgImage, pixels.height > pixels.width {
            let rotated = UIImage(cgImage: pixels, scale: 1, orientation: .left)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            image = UIGraphicsImageRenderer(size: rotated.size, format: format).image { _ in
                rotated.draw(at: .zero)
            }
        }
        if orientation == .landscapeLeft {
            XCTAssertGreaterThan(image.size.width, image.size.height)
        }
        guard let png = image.pngData() else { XCTFail("PNG encoding failed"); return }
        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = name + ".png"
        attachment.lifetime = .keepAlways
        add(attachment)

        app.terminate()
        XCUIDevice.shared.orientation = .portrait
    }

    func testCaptureAllFourteenCanonicalScreens() {
        captureScreen(named: "01_onboarding_dial", arguments: ["-UITEST_FORCE_ONBOARDING"], expectedIdentifier: "console_rotary_wheel")
        captureScreen(named: "02_console_chalk", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_THEME=chalk", "-UITEST_ARMED"], expectedIdentifier: "console_arm_switch")
        captureScreen(named: "03_console_graphite", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_THEME=graphite", "-UITEST_SEED_HISTORY", "-UITEST_ARMED"], expectedIdentifier: "console_arm_switch")
        captureScreen(named: "04_console_amber", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_THEME=amber", "-UITEST_SEED_HISTORY", "-UITEST_NIGHT"], expectedIdentifier: "console_arm_switch")
        captureScreen(named: "05_console_op1", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_THEME=op1", "-UITEST_SEED_HISTORY"], expectedIdentifier: "console_arm_switch")
        captureScreen(named: "06_disarm_safecracker", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_DISARM=safecracker"], expectedIdentifier: "disarm_emergency_bolt")
        captureScreen(named: "07_disarm_breaker", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_DISARM=breaker", "-UITEST_THEME=graphite"], expectedIdentifier: "disarm_emergency_bolt")
        captureScreen(named: "08_disarm_dualhold", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_DISARM=dualhold", "-UITEST_THEME=amber"], expectedIdentifier: "disarm_emergency_bolt")
        captureScreen(named: "09_winddown_drawer", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_FORCE_WINDDOWN", "-UITEST_THEME=graphite"])
        captureScreen(named: "10_nightstand_dock", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_FORCE_NIGHTSTAND", "-UITEST_ARMED"], orientation: .landscapeLeft, expectedIdentifier: "nightstand_clock")
        captureScreen(named: "11_telemetry_grid", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_SEED_HISTORY", "-UITEST_FORCE_TELEMETRY"])
        captureScreen(named: "12_morning_victory", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_SEED_HISTORY", "-UITEST_FORCE_VICTORY"], expectedIdentifier: "victory_dismiss_button")
        captureScreen(named: "13_paywall_pro", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_FORCE_PAYWALL"], expectedIdentifier: "paywall_cta_button")
        captureScreen(named: "14_settings_chassis", arguments: ["-UITEST_SKIP_ONBOARDING", "-UITEST_PRO_UNLOCKED", "-UITEST_FORCE_SETTINGS"])
    }
}
