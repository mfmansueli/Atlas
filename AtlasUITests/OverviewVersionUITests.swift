//
//  OverviewVersionUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 105's version card in the `ov-` DEBUG scenes (Lumen Journal 1.4,
/// nothing reaches Apple): the one thing to do in each state, one filled
/// button, rows that open in place, a fix with Undo, and the questions that
/// come before a release goes out.
@MainActor
final class OverviewVersionUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// `ov-a`: the title is the thing to do; Apple's questions come first,
    /// then what may be rejected.
    func testTheCardSaysTheOneThingToDo() {
        app.launch(debugScene: "ov-a")
        XCTAssertTrue(says("overview.version.title", "Answer 4 questions to submit 1.4", timeout: 15))
        XCTAssertTrue(says("overview.version.sentence", "people keep getting 1.3"))
        XCTAssertEqual(element("overview.version.answer").label, "Answer 4 Questions…")
        XCTAssertEqual(element("overview.version.step.1").label, "Step 1, Get it ready, now")
        XCTAssertTrue(says("overview.version.group.needs", "Apple needs this"))
        XCTAssertTrue(says("overview.version.group.risks", "Apple may reject 1.4 for this"))
        XCTAssertLessThan(element("overview.version.group.needs").frame.minY, element("overview.version.group.risks").frame.minY)
        XCTAssertEqual(element("sidebar.version").label, "Version 1.4, 4 answers left")
        XCTAssertTrue(element("sidebar.section.appInformation").label.contains("4 answers block App Review"), "The sidebar counts what the card counts")
        attach("ov-a")
    }

    /// Each state says its title and offers its own button.
    func testEachStateHasItsTitleAndButton() {
        let states: [(scene: String, title: String, button: String)] = [
            ("ov-part", "Answer 2 more questions to submit 1.4", "answer"),
            ("ov-risks", "Fix 2 things before you submit 1.4", "submit"),
            ("ov-ready", "1.4 is ready to submit", "submit"),
            ("ov-build", "Upload a build to start 1.4", "xcode"),
            ("ov-review", "Apple is reviewing 1.4", "cancel"),
            ("ov-rejected", "Apple rejected 1.4", "paste"),
            ("ov-fixes", "Read 3 fixes, then submit 1.4 again", "resubmit"),
            ("ov-approved", "Apple approved 1.4", "release"),
            ("ov-phased", "1.4 is reaching people little by little", "releaseAll"),
            ("ov-paused", "1.4 is paused on day 3", "pause"),
            ("ov-accepted", "Apple accepted 1.4", "appStoreConnect"),
            ("ov-live", "1.4 is on the App Store", "reviews"),
        ]
        for state in states {
            app.launch(debugScene: state.scene)
            XCTAssertTrue(says("overview.version.title", state.title, timeout: 15), state.scene)
            XCTAssertTrue(app.buttons["overview.version.\(state.button)"].firstMatch.exists, state.scene)
            attach(state.scene)
            app.terminate()
        }
    }

    /// The only build was refused: the card asks for a new one, and the row
    /// says why with Apple's codes in Details.
    func testABuildAppleRefusedIsOnTheCard() {
        app.launch(debugScene: "ov-build-refused")
        XCTAssertTrue(says("overview.version.title", "Upload a new build for 1.4", timeout: 15))
        XCTAssertTrue(app.buttons["overview.version.xcode"].exists)
        XCTAssertTrue(app.buttons["overview.row.refusedBuild"].label.hasPrefix("Apple couldn’t process build 214"))
        XCTAssertTrue(says("overview.row.refusedBuild.next", "Fix what Apple says in Details"))
        XCTAssertFalse(element("suggestion.details").exists)
        element("suggestion.details.toggle").click()
        XCTAssertTrue(says("suggestion.details", "90683 · Missing purpose string"))
        attach("ov-build-refused")
    }

    /// Nothing to do while Apple has the build, and no progress is made up.
    func testABuildAppleIsProcessingIsOnTheCard() {
        app.launch(debugScene: "ov-build-processing")
        XCTAssertTrue(says("overview.version.title", "Apple is processing build 213", timeout: 15))
        XCTAssertFalse(app.buttons["overview.version.xcode"].exists)
        XCTAssertEqual(element("sidebar.version").label, "Version 1.4, Processing build")
        attach("ov-build-processing")
    }

    /// Out for everyone: writing the next version is a click away, and
    /// starts nothing at Apple.
    func testALiveVersionOpensTheNextOne() {
        app.launch(debugScene: "ov-live")
        let edit = app.buttons["overview.version.editNext"]
        XCTAssertTrue(edit.waitForExistence(timeout: 15))
        XCTAssertEqual(edit.label, "Edit for 1.5")
        edit.click()
        XCTAssertTrue(element("workspace.storePage").waitForExistence(timeout: 10))
    }

    /// On the App Store with the two age rating answers Apple wants by
    /// January 12: the card asks for them, with the date, and Answer opens
    /// the questions.
    func testALiveVersionAsksForTheAnswersAppleWantsByADay() {
        app.launch(debugScene: "ov-due")
        XCTAssertTrue(says("overview.version.title", "1.4 is on the App Store", timeout: 15))
        XCTAssertTrue(says("overview.version.group.needs", "Apple needs this"))
        XCTAssertTrue(says("overview.version.sentence", "Apple needs 2 answers by"), "The date is written the Mac's way")
        attach("ov-due")
        app.buttons["overview.version.answer"].click()
        XCTAssertTrue(element("question.sheet").waitForExistence(timeout: 10))
        XCTAssertTrue(says("question.place", "1 of 2 · Age Rating"))
    }

    /// A row opens under itself with why, what happens next and one action,
    /// and closes again; opening another closes the first.
    func testARowOpensInPlace() {
        app.launch(debugScene: "ov-a")
        let ageRating = app.buttons["overview.row.ageRating"]
        XCTAssertTrue(ageRating.waitForExistence(timeout: 15))
        XCTAssertEqual(ageRating.value as? String, "Closed")
        ageRating.click()
        XCTAssertTrue(says("overview.row.ageRating.why", "Apple added 3 questions this fall"))
        XCTAssertEqual(ageRating.value as? String, "Open")
        XCTAssertTrue(app.buttons["overview.row.ageRating.action"].exists)

        app.buttons["overview.row.appCompliance"].click()
        XCTAssertTrue(element("overview.row.appCompliance.why").waitForExistence(timeout: 5))
        XCTAssertTrue(element("overview.row.ageRating.why").waitForNonExistence(timeout: 5), "One row is open at a time")
        app.buttons["overview.row.appCompliance"].click()
        XCTAssertTrue(element("overview.row.appCompliance.why").waitForNonExistence(timeout: 5))
    }

    /// Fix All changes only the version number, in Review & Push, with Undo.
    func testFixAllGoesToReviewAndPush() {
        app.launch(debugScene: "ov-a-row")
        let fix = app.buttons["overview.row.risk.whatsNew:otherVersion.action"]
        XCTAssertTrue(fix.waitForExistence(timeout: 15))
        XCTAssertEqual(fix.label, "Fix All 9")
        XCTAssertTrue(says("overview.row.risk.whatsNew:otherVersion.next", "changes only the version number"))
        attach("ov-a-row")
        fix.click()
        XCTAssertTrue(says("toast.text", "Fixed What’s New in 9 languages. In Review & Push."))
        XCTAssertTrue(says("workspace.reviewPushButton", "10 changes ready"))
        app.buttons["toast.undo"].click()
        XCTAssertTrue(says("workspace.reviewPushButton", "1 change ready"))
    }

    /// Submitting with risks left is possible, and never the filled button's
    /// promise: it says Submit Anyway….
    func testRisksDontStopTheSubmission() {
        app.launch(debugScene: "ov-risks")
        let submit = app.buttons["overview.version.submit"]
        XCTAssertTrue(submit.waitForExistence(timeout: 15))
        XCTAssertEqual(submit.label, "Submit Anyway…")
        XCTAssertEqual(element("sidebar.version").label, "Version 1.4, Can be submitted")
        submit.click()
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 10))
    }

    /// Pausing says what it does first, then the card says it's paused.
    func testPausingAsksFirst() {
        app.launch(debugScene: "ov-phased")
        let pause = app.buttons["overview.version.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 15))
        pause.click()
        let confirm = element("overview.version.confirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(says("overview.version.title", "1.4 is paused on day 3"))
        XCTAssertEqual(pause.label, "Resume")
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
