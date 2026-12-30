//
//  OverviewLaterUITests.swift
//  AtlasUITests
//

import XCTest

/// "When you have time" on the Overview (board 105): three rows, then Show
/// N More, one open at a time, Not Now with Undo; and the grow plan, which
/// gives the list its order and its numbers.
@MainActor
final class OverviewLaterUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testThreeRowsThenTheRest() {
        app.launch(debugScene: "ov-a")
        let more = element("overview.later.more")
        XCTAssertTrue(more.waitForExistence(timeout: 15))
        XCTAssertTrue(says("overview.later.title", "When you have time"))
        XCTAssertTrue(says("overview.later.detail", "Apple doesn’t need them"))
        XCTAssertEqual(more.label, "Show 3 More")
        XCTAssertFalse(app.buttons["overview.row.suggestions.locale.ko"].exists)
        more.bringIntoView(in: app)
        more.click()
        XCTAssertTrue(app.buttons["overview.row.suggestions.locale.ko"].waitForExistence(timeout: 5))
        XCTAssertEqual(more.label, "Show Less")
    }

    func testNotNowPutsARowOffAndUndoBringsItBack() {
        app.launch(debugScene: "ov-a-later")
        let row = app.buttons["overview.row.waiting.prices"]
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        XCTAssertTrue(says("overview.row.waiting.prices.why", "it was never sent"))
        XCTAssertEqual(app.buttons["overview.row.waiting.prices.action"].label, "Review…")
        attach("ov-a-later")
        element("overview.row.waiting.prices.notNow").click()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
        XCTAssertTrue(says("toast.text", "Put off for 2 weeks."))
        app.buttons["toast.undo"].click()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
    }

    // MARK: - The plan

    /// `ov-plan`: five numbered steps, the most useful first; what isn't in
    /// the plan follows under Show N More.
    func testThePlanIsTheOrderOfTheList() {
        app.launch(debugScene: "ov-plan")
        XCTAssertTrue(says("overview.later.title", "Plan to grow Lumen Journal", timeout: 15))
        XCTAssertTrue(says("overview.later.detail", "5 steps, most useful first"))
        for step in 1...5 {
            XCTAssertTrue(app.buttons["overview.row.plan.step-\(step)"].exists, "Step \(step)")
        }
        XCTAssertLessThan(element("overview.row.plan.step-1").frame.minY, element("overview.row.plan.step-2").frame.minY)
        XCTAssertFalse(element("overview.row.section.inAppEvents").exists)
        element("overview.later.more").click()
        XCTAssertTrue(element("overview.row.section.inAppEvents").waitForExistence(timeout: 5))
        attach("ov-plan")
    }

    /// `ov-plan-done`: a step in Xcode, one done and followed, and the
    /// dismissed one gone.
    func testDecidedStepsSayWhereTheyStand() {
        app.launch(debugScene: "ov-plan-done")
        XCTAssertTrue(says("overview.later.detail", "1 of 4 done · 1 in Xcode", timeout: 15))
        XCTAssertTrue(says("overview.row.plan.step-1", "In Xcode · waiting for a build"))
        XCTAssertTrue(says("overview.row.plan.step-2", "Atlas is checking how it goes"))
        XCTAssertFalse(element("overview.row.plan.step-3").exists)
        attach("ov-plan-done")
    }

    /// `ov-plan-run`: the bar counts the run; the list stays as it is.
    func testTheRunIsCountedInTheBar() {
        app.launch(debugScene: "ov-plan-run")
        XCTAssertTrue(says("autopilotBar.strip", "Making a grow plan", timeout: 20))
        XCTAssertTrue(says("overview.later.title", "When you have time"))
        XCTAssertTrue(app.buttons["autopilotBar.stop"].exists)
        attach("ov-plan-run")
    }

    /// `ov-plan-err`: the plan stopped; the list is still there.
    func testAPlanThatStoppedOffersTryAgain() {
        app.launch(debugScene: "ov-plan-err")
        XCTAssertTrue(element("overview.later.problem").waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["overview.later.tryAgain"].exists)
        XCTAssertTrue(app.buttons["overview.row.waiting.prices"].exists)
        attach("ov-plan-err")
    }

    /// `ov-bar`: the plan in the open bar; Accept Plan takes it.
    func testTheBarShowsThePlan() {
        app.launch(debugScene: "ov-bar")
        let card = element("barPlan.card")
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        XCTAssertTrue(card.label.contains("5 steps"), card.label)
        XCTAssertTrue(element("barPlan.show").exists)
        attach("ov-bar")
        // By its place: the chat’s scroll view has no hit point of its own.
        app.buttons["barPlan.accept"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click()
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "Once accepted, the Overview has it")
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func says(_ identifier: String, _ words: String, timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: "value CONTAINS %@ OR label CONTAINS %@", words, words)
        return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element(identifier))], timeout: timeout) == .completed
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
