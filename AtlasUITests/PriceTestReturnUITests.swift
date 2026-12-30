//
//  PriceTestReturnUITests.swift
//  AtlasUITests
//

import XCTest

/// A price test on an approved subscription: Apple starts the test price
/// on a day, and the old prices go in a second push once it has started.
/// The card in Results says so, and brings them back when they left
/// Review & Push. Scenes from `PriceTestDebugScenes`.
@MainActor
final class PriceTestReturnUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    func testAPushedTestSaysWhenItStarts() {
        app.launch(debugScene: "pt-starting")
        XCTAssertTrue(element("priceTest.card.starts").waitForExistence(timeout: 20))
        XCTAssertFalse(element("priceTest.card.return").exists)
    }

    func testTheOldPricesWaitInReviewAndPush() {
        app.launch(debugScene: "pt-return")
        XCTAssertTrue(element("priceTest.card.return.review").waitForExistence(timeout: 20))
        XCTAssertFalse(element("priceTest.card.return.add").exists)
    }

    /// Discarded in Review & Push: the card adds them again.
    func testDiscardedOldPricesAreAddedAgain() {
        app.launch(debugScene: "pt-return-lost")
        let add = element("priceTest.card.return.add")
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.click()
        XCTAssertTrue(element("priceTest.card.return.review").waitForExistence(timeout: 5))
        XCTAssertTrue(add.waitForNonExistence(timeout: 5))
    }
}
