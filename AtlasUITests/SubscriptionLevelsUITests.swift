//
//  SubscriptionLevelsUITests.swift
//  AtlasUITests
//

import XCTest

/// The order of plans in a subscription group, in the DEBUG scenes
/// `pr-levels`, `pr-levels-queued` and `pr-newsub-level` (sample data;
/// nothing leaves the Mac).
@MainActor
final class SubscriptionLevelsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testMovingAPlanWaitsInReviewAndPush() throws {
        app.launch(debugScene: "pr-levels")
        XCTAssertTrue(element("pricing.levels").waitForExistence(timeout: 20))
        XCTAssertTrue(element("pricing.levels.subscribers").exists)
        let add = app.buttons["pricing.levels.add"]
        XCTAssertFalse(add.isEnabled, "Nothing moved yet")

        app.popUpButtons["pricing.levels.lumen.plus.annual"].click()
        try XCTUnwrap(app.openMenuItem("Level 2")).click()
        XCTAssertTrue(add.isEnabled)
        add.click()

        XCTAssertTrue(element("pricing.levels").waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("pricing.product.details.level.notPushed").waitForExistence(timeout: 5))
    }

    func testAQueuedOrderShowsOnTheDetailsTab() {
        app.launch(debugScene: "pr-levels-queued")
        XCTAssertTrue(element("pricing.product.details.level.notPushed").waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["pricing.product.details.level.change"].exists)
    }

    func testANewSubscriptionHasALevel() {
        app.launch(debugScene: "pr-newsub-level")
        XCTAssertTrue(element("pricing.newSubscription").waitForExistence(timeout: 20))
        XCTAssertTrue(element("pricing.newSubscription.level").exists)
        XCTAssertTrue(element("pricing.newSubscription.level.note").exists)
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }
}
