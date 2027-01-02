//
//  ChartBalloonsUITests.swift
//  AtlasUITests
//

import XCTest

/// The balloons over the charts, in DEBUG scenes (nothing reaches Apple):
/// each scene opens one, VoiceOver's value says the same, and the pointer
/// opens it too.
@MainActor
final class ChartBalloonsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheOverviewsDailyChartSaysItsRate() {
        assertBalloon("an-funnel-day", chart: "analytics.funnel.chart.plot", contains: "this period")
    }

    func testAPushIsNamedOnItsDay() {
        assertBalloon("an-funnel-day-push", chart: "analytics.funnel.chart.plot", contains: "Pushed from Atlas")
    }

    func testADayStillArrivingSaysSo() {
        assertBalloon("an-funnel-day-new", chart: "analytics.funnel.chart.plot", contains: "Apple can still add")
    }

    func testAfterChangesChartSaysItsDay() {
        assertBalloon("an-chg-day", chart: "analytics.changes.chart.plot", contains: "impressions")
    }

    func testTheInspectorsLineSaysItsWeek() {
        assertBalloon("an-bd-day", chart: "analytics.breakdown.inspector.trend", contains: "–")
    }

    func testTheSaveRateSaysBothLines() {
        assertBalloon("an-sub-ret-week", chart: "analytics.retention.chart", contains: "no Message")
    }

    func testCrashesSayBothVersions() {
        assertBalloon("an-stab-day", chart: "analytics.stability.chart", contains: "sessions")
    }

    func testTheHistogramSaysItsCountries() {
        assertBalloon("pr-prod-hist-range", chart: "countries.histogram", contains: "countr")
    }

    func testThePointerOverTheHistogramOpensItsBalloon() {
        app.launch(debugScene: "pr-prod-hist")
        let chart = element("countries.histogram")
        XCTAssertTrue(chart.waitForExistence(timeout: 20))
        // The pointer may be over the chart from the test before.
        element("sidebar.settings").hover()
        expectation(for: NSPredicate(format: "value == nil OR value == ''"), evaluatedWith: chart)
        waitForExpectations(timeout: 5)
        chart.hover()
        expectation(for: NSPredicate(format: "value CONTAINS 'countr'"), evaluatedWith: chart)
        waitForExpectations(timeout: 5)
    }

    /// README-DS §37: the keyboard reaches every mark, and Esc leaves the
    /// chart.
    func testTheArrowsMoveFromMarkToMarkAndEscLeaves() {
        app.launch(debugScene: "pr-prod-hist")
        let chart = element("countries.histogram")
        XCTAssertTrue(chart.waitForExistence(timeout: 20))
        chart.click()
        app.typeKey(.rightArrow, modifierFlags: [])
        expectation(for: NSPredicate(format: "value CONTAINS 'countr'"), evaluatedWith: chart)
        waitForExpectations(timeout: 5)
        let first = chart.value as? String ?? ""
        // A chart with one range has nowhere to go; the sample has several.
        app.typeKey(.rightArrow, modifierFlags: [])
        expectation(for: NSPredicate(format: "value != %@ AND value CONTAINS 'countr'", first), evaluatedWith: chart)
        waitForExpectations(timeout: 5)
        app.typeKey(.escape, modifierFlags: [])
        expectation(for: NSPredicate(format: "value == ''"), evaluatedWith: chart)
        waitForExpectations(timeout: 5)
    }

    private func assertBalloon(_ scene: String, chart identifier: String, contains text: String, line: UInt = #line) {
        app.launch(debugScene: scene)
        let chart = element(identifier)
        XCTAssertTrue(chart.waitForExistence(timeout: 20), line: line)
        XCTAssertTrue((chart.value as? String ?? "").contains(text), "\(chart.value ?? "no value")", line: line)
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }
}
