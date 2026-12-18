import XCTest

final class BootstrapUITests: XCTestCase {
    @MainActor func testLaunch() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        XCTAssertTrue(app.staticTexts["console.identity"].waitForExistence(timeout: 5))
    }
}
