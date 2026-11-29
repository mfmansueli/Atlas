//
//  PricingOfferResultsUITests.swift
//  AtlasUITests
//

import XCTest

/// Pricing → Results (board 101) in each state: the trials card with a
/// bound for 0 of 24, the table with a worse offer and a price too early,
/// no offer yet, the grey skeleton, a key that can't read sales, and a
/// failed read. Scenes from `OfferResultsDebugScenes`.
@MainActor
final class PricingOfferResultsUITests: XCTestCase {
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

    /// The VoiceOver labels of the table's lines for one metric.
    private func rowLabels(_ metric: String) -> [String] {
        app.descendants(matching: .any).matching(identifier: "pricing.offerResults.row.\(metric)").allElementsBoundByIndex.map(\.label)
    }

    func testAFewDownloadsShowABoundAndTooFew() {
        app.launch(debugScene: "pr-trials")
        XCTAssertTrue(element("pricing.offerResults.trials").waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Trials: fewer than 1 in 10 start one"].exists)
        // The tile reads as one element: name, value, verdict, how sure.
        let starts = element("pricing.offerResults.tile.trialStartsPerDownload")
        XCTAssertTrue(starts.label.localizedCaseInsensitiveContains("under 1 in 10"))
        XCTAssertFalse(starts.label.contains("0%"))
        XCTAssertTrue(element("pricing.offerResults.timeToAnswer").exists)
        // The price waiting in Review & Push is in the table.
        XCTAssertTrue(element("pricing.offerResults.changes").exists)
        XCTAssertTrue(rowLabels("paidPerDownload").contains { $0.contains("Not pushed") && $0.contains("Waiting") })
        // The page switch has Results selected.
        XCTAssertTrue(element("pricing.page.results").exists)
    }

    func testABiggerAppShowsWorseAndTooEarly() {
        app.launch(debugScene: "pr-trials-big")
        XCTAssertTrue(element("pricing.offerResults.changes").waitForExistence(timeout: 20))
        // Each table line reads as one element, on its first cell.
        let lines = rowLabels("paidPerDownload")
        XCTAssertTrue(lines.contains { $0.contains("what matters") && $0.contains("Worse") })
        XCTAssertTrue(lines.contains { $0.contains("Too early") })
        // Introductory offers have no old values to put back.
        XCTAssertFalse(element("pricing.offerResults.restore").exists)
    }

    func testNoOfferYetIsEmpty() {
        app.launch(debugScene: "pr-trials-empty")
        XCTAssertTrue(element("pricing.offerResults.empty").waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["No offer to read yet"].exists)
        XCTAssertFalse(element("pricing.offerResults.changes").exists)
    }

    func testReadingShowsTheSkeleton() {
        app.launch(debugScene: "pr-trials-load")
        XCTAssertTrue(element("pricing.offerResults.loading").waitForExistence(timeout: 20))
        XCTAssertFalse(element("pricing.offerResults.trials").exists)
    }

    func testAKeyThatCantReadSalesSaysWhatToDo() {
        app.launch(debugScene: "pr-trials-err")
        XCTAssertTrue(element("pricing.offerResults.cantReadSales").waitForExistence(timeout: 20))
        XCTAssertTrue(element("pricing.offerResults.openSettings").exists)
        XCTAssertTrue(element("pricing.offerResults.details").exists)
        // The changes stay listed, unread.
        XCTAssertTrue(element("pricing.offerResults.changes").exists)
        XCTAssertFalse(element("pricing.offerResults.trials").exists)
    }

    func testAFailedReadOffersTryAgain() {
        app.launch(debugScene: "pr-trials-fail")
        XCTAssertTrue(element("pricing.offerResults.failed").waitForExistence(timeout: 20))
        XCTAssertTrue(element("pricing.offerResults.tryAgain").exists)
    }

    func testTheCanvasNamesOpenTheSameScenes() {
        app.launch(debugScene: "g-empty")
        XCTAssertTrue(element("pricing.offerResults.empty").waitForExistence(timeout: 20))
    }
}
