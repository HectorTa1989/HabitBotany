import XCTest

/// App Store screenshots, taken on an iPhone 6.9" simulator from a Debug build with the demo garden.
/// Each screen is attached to the test results at the simulator's full resolution (1320 x 2868).
final class AppStoreScreenshotsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func test1Welcome() {
        let app = launch(["-demoReset", "YES", "-onboardingFinished", "NO", "-demoHour", "8"])
        let start = app.buttons["Let's plant your first habit"]
        XCTAssertTrue(start.waitForExistence(timeout: 40))
        settle()
        shot("01-welcome")
        start.tap()
        XCTAssertTrue(element(app, "first seed").waitForExistence(timeout: 15))
        settle()
        shot("05-first-seed")
    }

    func test2Garden() {
        let app = launch(["-demoGarden", "YES", "-onboardingFinished", "YES", "-demoHour", "17"])
        let run = element(app, "Morning run")
        XCTAssertTrue(run.waitForExistence(timeout: 40))
        settle()
        shot("02-garden")
        run.tap()
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 15))
        settle()
        shot("03-plant")
        done.tap()
        let read = element(app, "Read 20 pages")
        XCTAssertTrue(read.waitForExistence(timeout: 15))
        read.tap()
        let water = app.buttons["Water today"]
        XCTAssertTrue(water.waitForExistence(timeout: 15))
        water.tap()
        XCTAssertTrue(element(app, "of growing").waitForExistence(timeout: 15), "No 30-day celebration")
        settle(4)
        shot("04-milestone")
    }

    func test3Night() {
        let app = launch(["-demoGarden", "YES", "-onboardingFinished", "YES", "-demoHour", "22"])
        XCTAssertTrue(element(app, "Morning run").waitForExistence(timeout: 40))
        settle()
        shot("06-night")
    }

    func test4Paywall() {
        let app = launch(["-demoGarden", "YES", "-onboardingFinished", "YES", "-demoHour", "17", "-showProPaywall"])
        let yearly = element(app, "Yearly")
        XCTAssertTrue(yearly.waitForExistence(timeout: 45))
        settle(3)
        // Scroll a little so the purchase button is fully in frame.
        let from = yearly.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -220)))
        settle(2)
        shot("07-pro")
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    private func element(_ app: XCUIApplication, _ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    /// Let animations and the plant art settle before the screenshot.
    private func settle(_ seconds: UInt32 = 3) { sleep(seconds) }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
