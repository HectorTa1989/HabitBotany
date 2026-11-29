import XCTest

/// Drives a short, real iPhone interaction for the CI demo video. The app
/// renders the tap rings in Debug when `-demoTouchIndicators` is supplied.
final class DemoVideoUITests: XCTestCase {
    func testInteractiveGardenWalkthrough() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-demoGarden", "YES", "-onboardingFinished", "YES",
            "-demoHour", "17", "-demoTouchIndicators"
        ]
        app.launch()

        let run = element(app, "Morning run")
        XCTAssertTrue(run.waitForExistence(timeout: 40))
        pause(2)
        run.tap()
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 15))
        pause(2)
        done.tap()

        let reading = element(app, "Read 20 pages")
        XCTAssertTrue(reading.waitForExistence(timeout: 15))
        pause(2)
        reading.tap()
        let water = app.buttons["Water today"]
        XCTAssertTrue(water.waitForExistence(timeout: 15))
        pause(1)
        water.tap()
        XCTAssertTrue(element(app, "of growing").waitForExistence(timeout: 15))
        pause(3)
    }

    private func element(_ app: XCUIApplication, _ text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    private func pause(_ seconds: UInt32) { sleep(seconds) }
}
