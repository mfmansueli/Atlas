//
//  NextUpUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 97's Next up on the DEBUG scenes in `NextUpDebugScenes`: the
/// card at the top of the Overview, the menu bar's menu, the sidebar's
/// amber badge and the version card.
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

    // MARK: - The card

    func testTheBlockerLeadsWithTheOnlyPrimaryButton() {
        app.launch(debugScene: "nu-c")
        XCTAssertTrue(element("overview.nextUpCard").waitForExistence(timeout: 10))
        XCTAssertTrue(element("nextUp.item.blocker.1.2.2").exists)
        XCTAssertEqual(app.buttons.matching(identifier: "nextUp.primary").count, 1)
        XCTAssertEqual(app.buttons["nextUp.primary"].label, "Answer…")
        XCTAssertTrue(staticText("8 things for Alba · the first one blocks App Review").exists)
        XCTAssertTrue(staticText("Ordered by impact: App Review, revenue, reach, polish.").exists)
    }

    func testAfterSixShowMoreShowsTheRest() {
        app.launch(debugScene: "nu-c")
        let more = app.buttons["nextUp.showMore"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        XCTAssertEqual(more.label, "Show 2 More")
        XCTAssertFalse(element("nextUp.item.finding.keywords").exists)
        more.click()
        XCTAssertTrue(element("nextUp.item.finding.keywords").waitForExistence(timeout: 5))
        XCTAssertFalse(more.exists)
    }

    func testTenThingsHideFour() {
        app.launch(debugScene: "nu-more")
        let more = app.buttons["nextUp.showMore"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        XCTAssertEqual(more.label, "Show 4 More")
    }

    func testTheActionDoesItsOwnThing() {
        app.launch(debugScene: "nu-c")
        let primary = app.buttons["nextUp.primary"]
        XCTAssertTrue(primary.waitForExistence(timeout: 10))
        primary.click()
        XCTAssertTrue(lastAction().contains("appInformation"))
    }

    func testLoadingIsAGreySkeletonWithAReadingLine() {
        app.launch(debugScene: "nu-load")
        XCTAssertTrue(staticText("Reading Alba from Apple…").waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["nextUp.primary"].exists)
    }

    func testNothingNeedsYou() {
        app.launch(debugScene: "nu-empty")
        XCTAssertTrue(staticText("Nothing needs you").waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["nextUp.showMore"].exists)
    }

    func testAppleNotAnsweringKeepsTheLastList() {
        app.launch(debugScene: "nu-err")
        XCTAssertTrue(element("nextUp.error").waitForExistence(timeout: 10))
        XCTAssertTrue(staticText("Apple didn’t answer.").exists)
        XCTAssertTrue(element("nextUp.item.blocker.1.2.2").exists)
        let tryAgain = app.buttons["Try Again"]
        XCTAssertTrue(tryAgain.exists)
        tryAgain.click()
        XCTAssertEqual(lastAction(), "Try Again")
    }

    func testFreeNamesTheOneAppAndPro() {
        app.launch(debugScene: "nu-free")
        XCTAssertTrue(staticText("On Free, Next up follows Alba. Pro follows all 5 apps.").waitForExistence(timeout: 10))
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

    // MARK: - Sidebar and version card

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
        let scene = element("nextUpScene.lastAction")
        return scene.exists ? text(of: scene) : text(of: element("menuBarScene.lastAction"))
    }
}
