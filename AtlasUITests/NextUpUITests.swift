//
//  NextUpUITests.swift
//  AtlasUITests
//

import XCTest

/// Next up in the menu bar (boards 97 and 103) and the sidebar's amber
/// badge, on the DEBUG scenes in `NextUpDebugScenes`. The Overview's own
/// list is in `OverviewLaterUITests`.
@MainActor
final class NextUpUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    // MARK: - Menu bar

    func testTheMenuShowsThreePerApp() {
        app.launch(debugScene: "nu-menu")
        XCTAssertTrue(element("menuBar.nextUp").waitForExistence(timeout: 10))
        XCTAssertTrue(staticText("Next up · 10 things").exists)
        let alba = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "menuBar.nextUp.6450100001."))
        XCTAssertEqual(alba.count, 3)
        XCTAssertTrue(app.buttons["menuBar.nextUp.more.6450100001"].exists)
        // Cue has nothing: one line, no list.
        XCTAssertTrue(app.buttons["menuBar.nextUp.empty"].exists)
    }

    /// Board 103: one app is open at a time.
    func testOpeningAnotherAppClosesTheFirst() {
        app.launch(debugScene: "nu-menu")
        let bruma = app.buttons["menuBar.nextUp.6450100002"]
        XCTAssertTrue(bruma.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["menuBar.nextUp.6450100002.waiting.changes"].exists)
        bruma.click()
        XCTAssertTrue(app.buttons["menuBar.nextUp.6450100002.waiting.changes"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["menuBar.nextUp.6450100001.blocker.1.2.2"].exists)
        bruma.click()
        XCTAssertTrue(app.buttons["menuBar.nextUp.6450100002.waiting.changes"].waitForNonExistence(timeout: 5))
    }

    func testAMenuLineOpensItsPlace() {
        app.launch(debugScene: "nu-menu")
        let blocker = app.buttons["menuBar.nextUp.6450100001.blocker.1.2.2"]
        XCTAssertTrue(blocker.waitForExistence(timeout: 10))
        blocker.click()
        XCTAssertEqual(lastAction(), "Open appInformation of 6450100001")
    }

    func testFreeListsTheOtherAppsAsPro() {
        app.launch(debugScene: "nu-mb-free")
        let pro = element("menuBar.nextUp.pro")
        XCTAssertTrue(pro.waitForExistence(timeout: 10))
        XCTAssertEqual(text(of: pro), "Bruma, Cue and 2 more · Pro")
    }

    // MARK: - Sidebar

    func testTheAmberBlockerBadgeWinsOverThePurpleCount() {
        app.launch(debugScene: "nu-sidebar")
        let badge = element("sidebar.blockerBadge")
        XCTAssertTrue(badge.waitForExistence(timeout: 10))
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "sidebar.blockerBadge").count, 1)
        XCTAssertTrue(staticText("4 answers left").exists)
        XCTAssertTrue(app.buttons["Answer…"].exists)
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
        text(of: element("menuBarScene.lastAction"))
    }
}
