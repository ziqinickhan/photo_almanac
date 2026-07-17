import XCTest

final class PhotoAlmanacUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAppLaunchesIntoPhotoAlmanac() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.navigationBars["Photo Almanac"].waitForExistence(timeout: 5))
    }
}
