//
//  AnalyticsTwoPathsUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 95 in its DEBUG scenes (Alba's numbers on Fieldnote; nothing
/// reaches Apple): the two paths to a download at the top of the
/// Overview, By source, the hatched days still arriving, the details on
/// demand, and the loading, too-few and failed states.
@MainActor
final class AnalyticsTwoPathsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheTwoPathsOpenTheOverview() {
        app.launch(debugScene: "an-paths")
        XCTAssertTrue(element("analytics.twoPath").waitForExistence(timeout: 15))
        XCTAssertTrue(element("analytics.twoPath.funnel").exists)
        for box in ["impressions", "page", "straight", "downloads"] {
            XCTAssertTrue(element("analytics.twoPath.\(box)").exists, "\(box) is one of the four boxes")
        }
        XCTAssertTrue(element("analytics.sources").exists)
        XCTAssertTrue(element("analytics.sources.row.search").exists)
        XCTAssertTrue(element("analytics.sources.row.appReferrer").exists, "Links show, with no impressions")
        XCTAssertTrue(element("analytics.sources.note").exists, "The newest days are still arriving")
        XCTAssertTrue(element("analytics.twoPath.chart").exists)
        XCTAssertTrue(element("analytics.periodStatus").exists)
        XCTAssertFalse(element("analytics.twoPath.details").exists, "Details stay closed until asked")

        element("analytics.twoPath.details.toggle").click()
        XCTAssertTrue(element("analytics.twoPath.details").waitForExistence(timeout: 5))
        XCTAssertTrue(element("analytics.kpis").exists, "Board 92's Overview follows")
    }

    func testTheDetailsSceneOpensThem() {
        app.launch(debugScene: "an-paths-det")
        XCTAssertTrue(element("analytics.twoPath.details").waitForExistence(timeout: 15))
    }

    func testABigAppHasTheSameParts() {
        app.launch(debugScene: "an-paths-big")
        XCTAssertTrue(element("analytics.twoPath").waitForExistence(timeout: 15))
        XCTAssertTrue(element("analytics.sources.row.search").exists)
        XCTAssertTrue(element("analytics.sources.row.browse").exists)
    }

    func testThePointerOverABarShowsThatDay() {
        app.launch(debugScene: "an-paths-big")
        let chart = element("analytics.twoPath.chart")
        XCTAssertTrue(chart.waitForExistence(timeout: 15))
        // The pointer may be over the chart from the test before.
        element("sidebar.settings").hover()
        expectation(for: NSPredicate(format: "value == nil OR value == ''"), evaluatedWith: chart)
        waitForExpectations(timeout: 5)
        scrollAboveTheBar(chart)
        chart.hover()
        expectation(for: NSPredicate(format: "value CONTAINS 'downloads'"), evaluatedWith: chart)
        waitForExpectations(timeout: 5)
    }

    func testTheBalloonSceneOpensIt() {
        app.launch(debugScene: "an-paths-day")
        let chart = element("analytics.twoPath.chart")
        XCTAssertTrue(chart.waitForExistence(timeout: 15))
        XCTAssertTrue((chart.value as? String ?? "").contains("downloads"))
    }

    func testLoadingShowsTheSkeleton() {
        app.launch(debugScene: "an-paths-load")
        XCTAssertTrue(element("analytics.twoPath.loading").waitForExistence(timeout: 15))
        XCTAssertFalse(element("analytics.twoPath").exists)
    }

    func testTooFewDownloadsShowNoRates() {
        app.launch(debugScene: "an-paths-empty")
        XCTAssertTrue(element("analytics.twoPath.empty").waitForExistence(timeout: 15))
        XCTAssertFalse(element("analytics.sources").exists)
    }

    func testAFailedCheckKeepsTheNumbersAndOffersTryAgain() {
        app.launch(debugScene: "an-paths-err")
        XCTAssertTrue(element("analytics.notice.refreshFailed").waitForExistence(timeout: 15))
        XCTAssertTrue(element("analytics.notice.tryAgain").exists)
        XCTAssertTrue(element("analytics.notice.details").exists, "Apple's code waits under Show Details")
        XCTAssertTrue(element("analytics.twoPath").exists, "The earlier numbers stay")
    }

    func testTheCanvasNamesWork() {
        app.launch(debugScene: "a")
        XCTAssertTrue(element("analytics.twoPath").waitForExistence(timeout: 15))
    }

    /// The chart starts below the window on a small screen: it's scrolled
    /// until all of it shows above the Autopilot bar.
    private func scrollAboveTheBar(_ chart: XCUIElement) {
        let bar = element("autopilotBar")
        for _ in 0..<20 where chart.frame.maxY > bar.frame.minY {
            element("workspace.analytics").scroll(byDeltaX: 0, deltaY: -60)
        }
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }
}
