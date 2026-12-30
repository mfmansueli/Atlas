//
//  ChangeAppUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 100, Change the App…: the sheet before it starts, the run's four
/// steps, the diff with the next step (upload a build in Xcode), the plan's
/// step waiting for the build, the build that includes the fix, linking
/// the project first, and the failure in amber with Try Again.
@MainActor
final class ChangeAppUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// `change-app`: why, change, project, branch, expected; Start on a Branch.
    func testTheSheetSaysWhatChangesAndWhere() {
        app.launch(debugScene: "change-app")
        let sheet = element("changeApp.sheet")
        XCTAssertTrue(sheet.waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("Show the Free Week in Onboarding", in: element("changeApp.title")))
        XCTAssertTrue(waitForText("Nothing is sent to Apple.", in: element("changeApp.subtitle")))
        XCTAssertTrue(waitForText("atlas/free-week-onboarding (new", in: element("changeApp.facts")))
        XCTAssertTrue(button("changeApp.start").exists)
        attach("f")
        button("changeApp.start").click()
        XCTAssertTrue(element("loop.runProgress").waitForExistence(timeout: 10), "Start on a Branch runs Claude Code")
    }

    /// `change-app-run`: the four steps, 2 of 4, the file being changed.
    func testTheRunIsCountedInFourSteps() {
        app.launch(debugScene: "change-app-run")
        let progress = element("loop.runProgress")
        XCTAssertTrue(progress.waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("Changing Lumen Journal on atlas/", in: element("changeApp.title")))
        XCTAssertTrue(waitForText("You can close this", in: element("changeApp.subtitle")))
        XCTAssertTrue(button("changeApp.stop").exists)
        XCTAssertTrue(button("changeApp.close").exists)
        attach("f-run")
    }

    /// `change-app-diff`: three files, the checks, next: upload in Xcode;
    /// Close hands it to the build watch.
    func testTheDiffNamesTheFilesAndTheNextStep() {
        app.launch(debugScene: "change-app-diff")
        XCTAssertTrue(element("changeApp.sheet").waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("3 Files Changed on atlas/free-week", in: element("changeApp.title")))
        XCTAssertTrue(element("diff.summary").exists)
        XCTAssertTrue(waitForText("14 tests passed", in: element("changeApp.checks")))
        XCTAssertTrue(waitForText("Next: upload a build in Xcode", in: element("changeApp.sheet")))
        XCTAssertTrue(button("changeApp.openInXcode").exists)
        attach("f-diff")
        button("changeApp.close").click()
        XCTAssertTrue(waitForText("In Xcode", in: element("overview.row.plan.step-2"), timeout: 5), "The plan's step waits for the build")
    }

    /// `change-app-wait`: the step in Xcode; Show Changes shows the diff again.
    func testTheStepWaitsForABuild() {
        app.launch(debugScene: "change-app-wait")
        let step = element("overview.row.plan.step-2")
        XCTAssertTrue(step.waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("waiting for a build", in: step))
        attach("f-wait")
        step.click()
        let show = button("overview.row.plan.step-2.action")
        XCTAssertTrue(show.waitForExistence(timeout: 5))
        XCTAssertEqual(show.label, "Show Changes")
        show.click()
        XCTAssertTrue(element("changeApp.sheet").waitForExistence(timeout: 5))
    }

    /// `change-app-ready`: build 45 includes the fix; Submit 1.4.
    func testTheBuildWithTheFixArrived() {
        app.launch(debugScene: "change-app-ready")
        XCTAssertTrue(element("changeApp.sheet").waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("Build 45 includes the fix", in: element("changeApp.sheet")))
        XCTAssertTrue(waitForText("Submit 1.4 for Review…", in: element("changeApp.sheet")))
        attach("f-ready")
    }

    /// `change-app-unlinked`: the project found, Use This Project.
    func testLinkingTheProjectComesFirst() {
        app.launch(debugScene: "change-app-unlinked")
        XCTAssertTrue(element("changeApp.sheet").waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("Link Lumen Journal’s Xcode Project", in: element("changeApp.title")))
        XCTAssertTrue(waitForText("Lumen.xcodeproj", in: element("changeApp.facts")))
        XCTAssertTrue(element("changeApp.chooseFolder").exists)
        attach("f-unlinked")
        button("changeApp.useProject").click()
        XCTAssertTrue(button("changeApp.start").waitForExistence(timeout: 5), "Linked, the sheet offers Start on a Branch")
    }

    /// `change-app-fail`: amber, where and why, the steps; Try Again (AI).
    func testAFailedBuildSaysWhereInAmber() {
        app.launch(debugScene: "change-app-fail")
        XCTAssertTrue(element("changeApp.sheet").waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("The Build Failed After the Change", in: element("changeApp.title")))
        XCTAssertTrue(waitForText("OnboardingView.swift, line 88", in: element("changeApp.failure")))
        XCTAssertTrue(waitForText("Build failed · Tests not run", in: element("changeApp.facts")))
        XCTAssertTrue(button("changeApp.retry").exists)
        attach("f-fail")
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
        return element.descendants(matching: .any).matching(predicate).firstMatch.exists
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
