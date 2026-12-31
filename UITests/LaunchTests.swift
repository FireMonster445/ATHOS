import XCTest

final class LaunchTests: XCTestCase {
  @MainActor func testLaunchAndBrowse() {
    let app = XCUIApplication()
    app.launch()
    if app.buttons["Inject"].waitForExistence(timeout: 3) { app.buttons["Inject"].tap() }
    XCTAssertTrue(app.navigationBars["Featured"].waitForExistence(timeout: 10))
    app.tabBars.buttons["Installed"].tap()
    XCTAssertTrue(app.navigationBars["Installed"].waitForExistence(timeout: 4))
  }
}
