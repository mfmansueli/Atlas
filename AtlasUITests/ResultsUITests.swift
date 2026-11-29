//
//  ResultsUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 98's Results on the DEBUG scenes in `ResultsDebugScenes`: each
/// change read for 28 days from its live date, Keep / Restore… on a worse
/// one, the details with the chart, the toast after a push and the
/// notifications.
@MainActor
final class ResultsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    // MARK: - The card

    func testAWorseChangeSaysItsDayAndAsksToKeepOrRestore() {
        app.launch(debugScene: "res-d")
        XCTAssertTrue(element("overview.results").waitForExistence(timeout: 10))
        XCTAssertTrue(element("results.row.debug.screenshots").exists)
        XCTAssertTrue(staticText("Search taps halved since the new screenshots").exists)
        XCTAssertTrue(text(of: element("results.reading")).contains("day 12 of 28 · final reading Dec 14"))
        XCTAssertEqual(text(of: element("results.comparison")), "Where screenshots didn’t change: 4% → 4%")
        XCTAssertTrue(app.buttons["results.keep"].exists)
        XCTAssertTrue(app.buttons["results.restore"].exists)
    }

    func testKeepTakesTheDecisionAway() {
        app.launch(debugScene: "res-d")
        let keep = app.buttons["results.keep"]
        XCTAssertTrue(keep.waitForExistence(timeout: 10))
        keep.click()
        XCTAssertTrue(lastAction().hasPrefix("Keep"))
        XCTAssertFalse(app.buttons["results.restore"].exists)
    }

    func testAChangeNotLiveYetWaitsForItsVersion() {
        app.launch(debugScene: "res-d")
        XCTAssertTrue(element("results.row.debug.subtitle").waitForExistence(timeout: 10))
        let submit = app.buttons["results.submit"]
        XCTAssertTrue(submit.exists)
        submit.click()
        XCTAssertEqual(lastAction(), "Submit for Review…")
    }

    func testAPriceIsTooEarlyOnItsFirstDay() {
        app.launch(debugScene: "res-d")
        XCTAssertTrue(element("results.row.debug.price").waitForExistence(timeout: 10))
        XCTAssertTrue(staticText("Live since Nov 29; Atlas needs at least 7 days of downloads.").exists)
    }

    func testTheFinalReadingIsDayTwentyEight() {
        app.launch(debugScene: "res-final")
        let reading = element("results.reading")
        XCTAssertTrue(reading.waitForExistence(timeout: 10))
        XCTAssertTrue(text(of: reading).hasSuffix("final reading, day 28 of 28"))
        XCTAssertTrue(app.buttons["results.restore"].exists)
    }

    func testEmptyLoadingAndError() {
        app.launch(debugScene: "res-empty")
        XCTAssertTrue(staticText("No results yet").waitForExistence(timeout: 10))
        app.terminate()

        app.launch(debugScene: "res-load")
        XCTAssertTrue(staticText("Reading Apple’s reports…").waitForExistence(timeout: 10))
        app.terminate()

        app.launch(debugScene: "res-err")
        XCTAssertTrue(element("results.error").waitForExistence(timeout: 10))
        XCTAssertTrue(staticText("Couldn’t read today’s numbers.").exists)
        XCTAssertTrue(element("results.row.debug.screenshots").exists)
    }

    func testFourVerdictsReadInOrder() {
        app.launch(debugScene: "res-big")
        XCTAssertTrue(element("results.row.debug.big.worse").waitForExistence(timeout: 10))
        XCTAssertTrue(element("results.row.debug.big.better").exists)
        XCTAssertTrue(element("results.row.debug.big.same").exists)
        XCTAssertTrue(element("results.row.debug.big.early").exists)
        XCTAssertLessThan(element("results.row.debug.big.worse").frame.minY, element("results.row.debug.big.better").frame.minY)
    }

    // MARK: - Details and Restore…

    func testTheDetailsDrawTheChart() {
        app.launch(debugScene: "res-det")
        XCTAssertTrue(element("results.chart").waitForExistence(timeout: 10))
        XCTAssertTrue(element("results.detail").exists)
        XCTAssertTrue(app.buttons["Keep"].exists)
    }

    func testRestoreConfirmsWhatGoesBackAndOnlyQueuesIt() {
        app.launch(debugScene: "res-restore")
        XCTAssertTrue(element("results.restoreSheet").waitForExistence(timeout: 10))
        let confirm = app.buttons["results.restore.confirm"]
        XCTAssertTrue(confirm.exists)
        XCTAssertTrue(app.buttons["Cancel"].exists)
        confirm.click()
        XCTAssertEqual(lastAction(), "Restore Screenshots: queued in Review & Push")
    }

    // MARK: - After a push, notifications

    func testThePushToastSaysWhatGoesLiveAndWhen() {
        app.launch(debugScene: "res-push")
        XCTAssertTrue(staticText("Pushed 6 changes. 4 go live after 1.2.2’s review.").waitForExistence(timeout: 10))
        let show = app.buttons["Show in Activity"]
        XCTAssertTrue(show.exists)
        show.click()
        XCTAssertEqual(lastAction(), "Show in Activity")
    }

    func testTheNotificationsShowFirstFinalAndPrice() {
        app.launch(debugScene: "res-notif")
        XCTAssertTrue(element("results.notice.final").waitForExistence(timeout: 10))
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "results.notice.first").count, 2)
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    /// A Text by its words: macOS exposes them as the value or the label.
    private func staticText(_ words: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "value == %@ OR label == %@", words, words)).firstMatch
    }

    private func text(of element: XCUIElement) -> String {
        (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
    }

    private func lastAction() -> String {
        text(of: element("resultsScene.lastAction"))
    }
}
