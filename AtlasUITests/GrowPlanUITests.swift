//
//  GrowPlanUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 99, the grow plan on Overview: the plan arrived (five steps by
/// impact, each with its kind of action), the run counted in its units,
/// the run that stopped early in amber, steps decided (done, in Xcode,
/// dismissed with Undo), the empty card, the Autopilot bar's Plan of 3,
/// and Italy left out.
@MainActor
final class GrowPlanUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// `grow-plan`: five steps, the safety line, Accept Plan accepts them.
    func testThePlanArrivesWithFiveStepsAndAcceptPlan() {
        app.launch(debugScene: "grow-plan")
        let card = element("growPlan.card")
        XCTAssertTrue(card.waitForExistence(timeout: 15), "The grow plan shows on Overview")
        XCTAssertTrue(waitForText("5 steps by impact · from Claude Code", in: element("growPlan.summary")))
        for order in 1...5 {
            XCTAssertTrue(element("growPlan.step.\(order)").exists, "Step \(order)")
        }
        XCTAssertTrue(button("growPlan.answer.1").exists, "What blocks App Review is answered")
        XCTAssertTrue(button("growPlan.changeApp.2").exists, "The app's code is changed with Change the App…")
        XCTAssertTrue(button("growPlan.accept.3").exists)
        XCTAssertTrue(waitForText("Accepting adds each step to Next up. Nothing is sent yet.", in: element("growPlan.safety")))
        attach("e")

        button("growPlan.acceptPlan").click()
        XCTAssertTrue(waitForText("5 of 5 accepted", in: element("growPlan.summary")))
        XCTAssertTrue(button("growPlan.undo.3").waitForExistence(timeout: 5), "An accepted step offers Undo")
        XCTAssertFalse(button("growPlan.acceptPlan").exists, "Once decided, the plan has no Accept Plan")
    }

    /// `grow-plan`: Dismiss dims a step and Undo brings it back.
    func testDismissAndUndoAStep() {
        app.launch(debugScene: "grow-plan")
        let dismiss = button("growPlan.dismiss.3")
        XCTAssertTrue(dismiss.waitForExistence(timeout: 15))
        dismiss.click()
        XCTAssertTrue(waitForText("1 dismissed", in: element("growPlan.summary")))
        let undo = button("growPlan.undo.3")
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        undo.click()
        XCTAssertTrue(button("growPlan.accept.3").waitForExistence(timeout: 5))
    }

    /// `grow-plan`: Change the App… on step 2 opens its sheet.
    func testChangeTheAppOpensItsSheet() {
        app.launch(debugScene: "grow-plan")
        let change = button("growPlan.changeApp.2")
        XCTAssertTrue(change.waitForExistence(timeout: 15))
        change.click()
        XCTAssertTrue(element("changeApp.sheet").waitForExistence(timeout: 5))
    }

    /// `grow-plan-run`: the run at its unit, counted.
    func testTheRunIsCountedInUnits() {
        app.launch(debugScene: "grow-plan-run")
        let progress = element("loop.runProgress")
        XCTAssertTrue(progress.waitForExistence(timeout: 15), "The run's units show")
        XCTAssertTrue(waitForText("Claude Code is making a plan for Lumen Journal", in: element("growPlan.summary")))
        XCTAssertTrue(waitForText("of 4", in: progress, timeout: 10))
        attach("e-run")
    }

    /// `grow-plan-error`: amber, with Try Again (AI).
    func testAStoppedRunSaysWhyInAmber() {
        app.launch(debugScene: "grow-plan-error")
        let failed = element("growPlan.failed")
        XCTAssertTrue(failed.waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("The plan stopped before it was ready.", in: failed))
        XCTAssertTrue(button("growPlan.start").exists, "Try Again")
        attach("e-err")
    }

    /// `grow-plan-partial`: done, in Xcode with Open, dismissed with Undo.
    func testDecidedStepsSayWhereTheyStand() {
        app.launch(debugScene: "grow-plan-partial")
        XCTAssertTrue(element("growPlan.card").waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("2 of 5 accepted · 1 done · 1 dismissed", in: element("growPlan.summary")))
        XCTAssertTrue(waitForText("In Xcode", in: element("growPlan.step.2")))
        XCTAssertTrue(button("growPlan.open.2").exists, "The change in Xcode opens")
        XCTAssertTrue(button("growPlan.undo.4").exists, "The dismissed step offers Undo")
        XCTAssertTrue(button("growPlan.accept.5").exists, "The last step still waits")
        XCTAssertTrue(waitForText("Results reads each step", in: element("growPlan.safety")))
        attach("e-partial")
    }

    /// `grow-plan-empty`: Make a Grow Plan.
    func testBeforeThePlanTheCardStartsOne() {
        app.launch(debugScene: "grow-plan-empty")
        XCTAssertTrue(button("growPlan.start").waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("Up to 5 steps by impact", in: element("growPlan.summary")))
    }

    /// `grow-plan-bar`: Plan of 3 in the open bar; Accept Plan decides it.
    func testTheBarShowsThePlanOfThree() {
        app.launch(debugScene: "grow-plan-bar")
        let card = element("barPlan.card")
        XCTAssertTrue(card.waitForExistence(timeout: 15), "The open bar shows the plan")
        XCTAssertTrue(waitForText("Plan of 3", in: card))
        XCTAssertTrue(button("barPlan.show").exists)
        attach("e-bar")
        button("barPlan.accept").click()
        XCTAssertFalse(card.waitForExistence(timeout: 2) && card.isHittable, "Once accepted, Overview has it")
    }

    /// `grow-plan-out`: Italy left out: step 3 is German, with its note.
    func testItalyLeftOutReplacesTheItalianStep() {
        app.launch(debugScene: "grow-plan-out")
        let step = element("growPlan.step.3")
        XCTAssertTrue(step.waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("German subtitle and keywords", in: step))
        attach("e-out")
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func button(_ identifier: String) -> XCUIElement {
        app.buttons[identifier].firstMatch
    }

    private func waitForText(_ text: String, in element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)
        if XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout) == .completed { return true }
        // A container's words are its texts'.
        return element.staticTexts.containing(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)).firstMatch.exists
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
