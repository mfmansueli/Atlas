//
//  AnalyticsOwnTrafficUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 96 in its DEBUG scenes (Alba's numbers on Fieldnote; this Mac's
/// region and both ratings say Italy): "Is this you?", Leave Italy Out
/// with its toast and Undo, the quiet line, Break It Down's greyed row,
/// It's Real Traffic, and the recalculating and failed states.
@MainActor
final class AnalyticsOwnTrafficUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testLeavingItalyOutAndUndo() {
        app.launch(debugScene: "an-own")
        XCTAssertTrue(element("analytics.ownTraffic").waitForExistence(timeout: 15))
        XCTAssertTrue(element("analytics.ownTraffic.leaveOut").exists)
        XCTAssertTrue(element("analytics.ownTraffic.keepIn").exists)

        element("analytics.ownTraffic.details.toggle").click()
        XCTAssertTrue(element("analytics.ownTraffic.details").waitForExistence(timeout: 5))

        element("analytics.ownTraffic.leaveOut").click()
        XCTAssertTrue(element("toast.undo").waitForExistence(timeout: 5))
        XCTAssertTrue(element("quietFilter.line").waitForExistence(timeout: 5))
        XCTAssertFalse(element("analytics.ownTraffic").exists, "Answered: the card goes")

        element("toast.undo").click()
        XCTAssertTrue(element("analytics.ownTraffic").waitForExistence(timeout: 5), "Undo: Italy is back, and so is the question")
    }

    func testTheDetailsSceneOpensWhy() {
        app.launch(debugScene: "an-own-det")
        XCTAssertTrue(element("analytics.ownTraffic.details").waitForExistence(timeout: 15))
    }

    func testLeftOutShowsTheQuietLineAndIncludeAgain() {
        app.launch(debugScene: "an-own-out")
        XCTAssertTrue(element("quietFilter.line").waitForExistence(timeout: 15))
        XCTAssertTrue(element("analytics.periodStatus").exists)
        element("quietFilter.include").click()
        XCTAssertTrue(element("quietFilter.line").waitForNonExistence(timeout: 5))
    }

    func testBreakItDownGreysItaly() {
        app.launch(debugScene: "an-own-bd")
        XCTAssertTrue(element("analytics.breakdown.leftOut.IT").waitForExistence(timeout: 15))
        let includeAgain = element("analytics.breakdown.includeAgain.IT")
        includeAgain.bringIntoView(in: app)
        includeAgain.click()
        XCTAssertTrue(element("analytics.breakdown.leftOut.IT").waitForNonExistence(timeout: 5))
    }

    func testRealTrafficIsNotAskedAgain() {
        app.launch(debugScene: "an-own-real")
        XCTAssertTrue(element("analytics.twoPath").waitForExistence(timeout: 15))
        XCTAssertFalse(element("analytics.ownTraffic").exists)
        XCTAssertTrue(element("toast.undo").exists)
    }

    func testRecalculatingCanBeCancelled() {
        app.launch(debugScene: "an-own-load")
        XCTAssertTrue(element("analytics.twoPath.loading").waitForExistence(timeout: 15))
        element("quietFilter.include").click()
        XCTAssertTrue(element("analytics.twoPath").waitForExistence(timeout: 5))
    }

    func testAFailedRecalculationOffersTryAgain() {
        app.launch(debugScene: "an-own-err")
        XCTAssertTrue(element("analytics.ownTraffic.failed").waitForExistence(timeout: 15))
        XCTAssertTrue(element("analytics.ownTraffic.tryAgain").exists)
    }

    func testTheCanvasNamesWork() {
        app.launch(debugScene: "b-bd")
        XCTAssertTrue(element("analytics.breakdown.leftOut.IT").waitForExistence(timeout: 15))
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }
}
