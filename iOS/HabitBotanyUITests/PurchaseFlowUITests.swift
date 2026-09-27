import XCTest

/// Buys HabitBotany Pro (yearly) through the RevenueCat Paywall and the RevenueCat Test Store, then checks
/// that the `habitbotany_pro` entitlement is active after a relaunch. Needs a Debug build (Test Store key)
/// and a network connection. Each step attaches a screenshot to the test results.
final class PurchaseFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testYearlyTestStorePurchaseUnlocksPro() {
        let app = XCUIApplication()
        app.launchArguments = ["-showProPaywall"]
        app.launch()

        // 1. The paywall shows the current offering. Pick the yearly plan.
        let yearly = element(in: app, labelContainingAny: ["Yearly", "Annual", "/ year", "/year"])
        XCTAssertTrue(yearly.waitForExistence(timeout: 45), "The paywall did not show a yearly plan")
        snapshot(app, "1-paywall")
        yearly.tap()

        // 2. The purchase button's label depends on the paywall design.
        let purchase = app.buttons.matching(NSPredicate(format:
            "(label CONTAINS[c] 'purchase' OR label CONTAINS[c] 'continue' OR label CONTAINS[c] 'subscribe' OR " +
            "label CONTAINS[c] 'grow with' OR label CONTAINS[c] 'start' OR label CONTAINS[c] 'unlock' OR label CONTAINS[c] 'buy') " +
            "AND NOT (label CONTAINS[c] 'restore') AND NOT (label CONTAINS[c] '$')")).firstMatch
        XCTAssertTrue(purchase.waitForExistence(timeout: 10), "No purchase button on the paywall")
        purchase.tap()

        // 3. The Test Store asks how the purchase should end.
        let dialog = app.alerts["Test Store Purchase"]
        XCTAssertTrue(dialog.waitForExistence(timeout: 30), "The Test Store purchase dialog did not appear")
        let product = dialog.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Product ID: yearly'")).firstMatch
        XCTAssertTrue(product.exists, "The dialog is not for the yearly product")
        snapshot(app, "2-test-store-dialog")
        dialog.buttons["Test valid purchase"].tap()

        // 4. A completed purchase closes the paywall.
        XCTAssertTrue(yearly.waitForNonExistence(timeout: 30), "The paywall stayed open after the purchase")
        snapshot(app, "3-after-purchase")

        // 5. After a relaunch, RevenueCat reports habitbotany_pro as active: the shop shows the Pro state.
        app.terminate()
        app.launchArguments = ["-showShop"]
        app.launch()
        let proState = element(in: app, labelContainingAny: ["Your Pro garden is growing"])
        XCTAssertTrue(proState.waitForExistence(timeout: 45), "Pro is not active after the purchase")
        XCTAssertTrue(element(in: app, labelContainingAny: ["Renews "]).exists, "No renewal date for the yearly plan")
        snapshot(app, "4-shop-pro")

        // 6. The Customer Center now has a subscription to manage.
        app.terminate()
        app.launchArguments = ["-showCustomerCenter"]
        app.launch()
        _ = element(in: app, labelContainingAny: ["Yearly", "79.99", "Subscription", "Renews"]).waitForExistence(timeout: 30)
        snapshot(app, "5-customer-center")
    }

    private func element(in app: XCUIApplication, labelContainingAny texts: [String]) -> XCUIElement {
        let predicates = texts.map { NSPredicate(format: "label CONTAINS[c] %@", $0) }
        return app.descendants(matching: .any).matching(NSCompoundPredicate(orPredicateWithSubpredicates: predicates)).firstMatch
    }

    private func snapshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
