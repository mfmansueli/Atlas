//
//  PriceOnADayUITests.swift
//  AtlasUITests
//

import XCTest

/// A price that starts on a later day, for the app itself and for an
/// in-app purchase, in the DEBUG scenes `app-price-dated-sheet`,
/// `app-price-scheduled`, `pr-prod-life-later` and `pr-prod-life-date`
/// (sample data; nothing leaves the Mac).
@MainActor
final class PriceOnADayUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheAppsPriceTakesADay() {
        app.launch(debugScene: "app-price-dated-sheet")
        XCTAssertTrue(element("pricing.appPriceSheet").waitForExistence(timeout: 20))
        XCTAssertTrue(element("pricing.appPriceSheet.start").waitForExistence(timeout: 5))
        XCTAssertTrue(element("pricing.appPriceSheet.date").exists)
    }

    func testTheAppsScheduledPriceIsTakenBack() {
        app.launch(debugScene: "app-price-scheduled")
        let cancel = element("pricing.appPrice.cancelScheduled.USA")
        XCTAssertTrue(cancel.waitForExistence(timeout: 20))
        XCTAssertTrue(element("pricing.appPrice.scheduled.USA").exists)
        cancel.click()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))
    }

    /// Japan has a price for a later day: Cancel takes it away with the
    /// next push, and the row's Undo keeps it.
    func testAnInAppPurchasesScheduledPriceIsTakenBackAndKept() {
        app.launch(debugScene: "pr-prod-life-later")
        let cancel = element("countries.cancelScheduled.JPN")
        XCTAssertTrue(cancel.waitForExistence(timeout: 20))
        cancel.click()
        let undo = element("countries.undo.JPN")
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        undo.click()
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
    }

    func testAnInAppPurchasesPricesCanStartOnADate() throws {
        app.launch(debugScene: "pr-prod-life-date")
        XCTAssertTrue(element("countries.undo.BRA").waitForExistence(timeout: 20))
        let start = element("countries.start")
        XCTAssertTrue(start.exists)
        XCTAssertTrue(start.isEnabled)
        start.click()
        try XCTUnwrap(app.openMenuItem("As Soon as Apple Allows")).click()
        XCTAssertTrue(element("countries.undo.BRA").exists, "The price stays queued")
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }
}
