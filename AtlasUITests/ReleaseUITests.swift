//
//  ReleaseUITests.swift
//  AtlasUITests
//

import XCTest

/// Submit for Review and release in their DEBUG scenes (board 39; Lumen
/// Journal 1.4, nothing reaches Apple): the Overview's version card before
/// and after submitting, the Submit sheet, and what each status offers.
@MainActor
final class ReleaseUITests: XCTestCase {
    private var app: XCUIApplication!
    private let version = "version.lumen-v14"

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testBeforeSubmittingTheCardSaysWhatIsMissing() {
        app.launch(debugScene: "rel-prep")
        XCTAssertTrue(element("overview.version").waitForExistence(timeout: 15))
        XCTAssertTrue(waitFor("overview.version.title", "3 things left before you submit 1.4"))
        XCTAssertEqual(element("overview.version.answer").label, "Answer 2 Questions…")
        XCTAssertTrue(element("overview.row.whatsNew").label.hasPrefix("What’s New in Italian"), element("overview.row.whatsNew").label)
        XCTAssertFalse(element("overview.version.submit").exists, "What’s missing comes first")
        attach("rel-prep")
        element("overview.row.encryption").click()
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 10), "The Submit sheet asks the encryption question")
    }

    /// What Apple needs is asked first, one question per page; then the
    /// list, and one button with how many go.
    func testTheQuestionsComeBeforeTheList() {
        app.launch(debugScene: "rel-sheet")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        XCTAssertTrue(waitFor("submit.title", "What’s New in Italian"))
        XCTAssertTrue(waitFor("submit.sentence", "1 of 2"))
        XCTAssertTrue(element("submit.whatsNew.suggestion").exists, "Claude Code wrote it: it’s here to read")
        XCTAssertEqual(element("submit.continue").label, "Accept and Continue")
        XCTAssertFalse(element("submit.submit").exists)
        attach("rel-sheet")

        element("submit.continue").click()
        XCTAssertTrue(waitFor("submit.title", "Does 1.4 use encryption?"))
        XCTAssertFalse(element("submit.continue").isEnabled, "Apple’s question is the person’s to answer")
        element("submit.encryption.exempt").click()
        element("submit.continue").click()

        XCTAssertTrue(waitFor("submit.title", "Ready to submit"))
        // The accepted What's New isn't pushed yet: it goes first.
        XCTAssertTrue(element("submit.text.sentFirst").exists)
        let submit = element("submit.submit")
        XCTAssertTrue(submit.isEnabled)
        XCTAssertTrue(submit.label.hasPrefix("Submit "), submit.label)
        attach("rel-sheet-ok")
        submit.click()
        XCTAssertTrue(element("submit.sheet").waitForNonExistence(timeout: 20))
        // With the Mood Calendar, which was ready too.
        XCTAssertTrue(waitFor("overview.version.title", "1.4 and 1 more are waiting for Apple"))
    }

    /// Unanswered Age Rating questions come before the list too.
    func testAgeRatingQuestionsAreAskedInTheSheet() {
        app.launch(debugScene: "rel-sheet-blocked")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        XCTAssertTrue(element("submit.continue").waitForExistence(timeout: 20))
        XCTAssertFalse(element("submit.submit").exists)
        attach("rel-sheet-blocked")
    }

    /// The build comes from the version's row, and one Apple is still
    /// processing can't be chosen.
    func testTheBuildIsChosenFromTheVersionsRow() {
        app.launch(debugScene: "su-ready")
        let change = element("submit.row.\(version).button")
        XCTAssertTrue(change.waitForExistence(timeout: 20))
        change.click()
        XCTAssertTrue(waitFor("submit.title", "Build for 1.4"))
        XCTAssertTrue(element("submit.build.212").isSelected)
        XCTAssertFalse(element("submit.build.213").isEnabled)
        attach("su-bld")
        element("submit.build.211").click()
        element("submit.use").click()
        XCTAssertTrue(waitFor("submit.title", "Ready to submit"))
        XCTAssertTrue(waitFor("submit.check.\(version)", "build 211"))
    }

    func testChangesNotPushedYetGoFirst() {
        app.launch(debugScene: "su-push")
        let waiting = element("submit.text.sentFirst")
        XCTAssertTrue(waiting.waitForExistence(timeout: 20))
        XCTAssertTrue(text(of: waiting).contains("4 changes"), text(of: waiting))
        attach("su-push")
        element("submit.row.sentFirst.button").click()
        XCTAssertTrue(element("review.sheet").waitForExistence(timeout: 10), "Read Them… opens Review & Push")
    }

    func testWaitingForReviewCanBeCanceled() {
        app.launch(debugScene: "rel-wait")
        XCTAssertTrue(waitFor("overview.version.title", "1.4 and 1 more are waiting for Apple", timeout: 15))
        XCTAssertEqual(element("overview.version.step.2").label, "Step 2, Apple reviews it, now")
        attach("rel-wait")
        element("overview.version.cancel").click()
        let confirm = element("overview.version.confirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(waitFor("overview.version.title", "3 things left before you submit 1.4"), "It can be edited again")
    }

    /// Apple lets a version be taken back once App Review has started too.
    func testAVersionInReviewCanBeTakenBack() {
        app.launch(debugScene: "rel-review")
        let cancel = element("overview.version.cancel")
        XCTAssertTrue(cancel.waitForExistence(timeout: 15))
        XCTAssertTrue(waitFor("overview.version.title", "Apple is reviewing 1.4"))
        cancel.click()
        let confirm = element("overview.version.confirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(waitFor("overview.version.title", "3 things left before you submit 1.4"), "It can be edited again")
    }

    func testAnApprovedVersionIsReleasedByThePerson() {
        app.launch(debugScene: "rel-pending")
        let release = element("overview.version.release")
        XCTAssertTrue(release.waitForExistence(timeout: 15))
        XCTAssertEqual(release.label, "Release 1.4…")
        XCTAssertTrue(waitFor("overview.version.title", "Apple approved 1.4"))
        attach("rel-pending")
        release.click()
        let confirm = element("overview.version.confirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(waitFor("overview.version.title", "1.4 is reaching people little by little"))
    }

    func testAPhasedReleasePausesAndResumes() {
        app.launch(debugScene: "rel-phased")
        let pause = element("overview.version.pause")
        XCTAssertTrue(pause.waitForExistence(timeout: 15))
        XCTAssertTrue(waitFor("overview.version.sentence", "Day 3 of 7"))
        XCTAssertEqual(pause.label, "Pause…")
        attach("rel-phased")
        pause.click()
        let confirm = element("overview.version.confirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "Pausing says what it does first")
        confirm.click()
        XCTAssertTrue(waitFor("overview.version.title", "1.4 is paused on day 3"))
        XCTAssertEqual(pause.label, "Resume")
        attach("rel-paused")
        pause.click()
        XCTAssertTrue(waitFor("overview.version.title", "1.4 is reaching people little by little"), "Resuming asks nothing")
    }

    func testARejectedVersionAsksForApplesMessage() {
        app.launch(debugScene: "rel-rejected")
        XCTAssertTrue(waitFor("overview.version.title", "Apple rejected 1.4", timeout: 15))
        XCTAssertTrue(element("overview.version.appStoreConnect").exists, "Where the message is")
        XCTAssertTrue(element("overview.row.submitAgain").exists)
        attach("rel-rejected")
        element("overview.version.paste").click()
        XCTAssertTrue(element("rejection.sheet").waitForExistence(timeout: 10))
    }

    func testAWriteAppStoreConnectRefusesSaysSo() {
        app.launch(debugScene: "rel-refused")
        XCTAssertTrue(element("overview.version.cancel").waitForExistence(timeout: 15))
        element("overview.version.cancel").click()
        element("overview.version.confirm").click()
        XCTAssertTrue(element("overview.version.error").waitForExistence(timeout: 10))
        XCTAssertTrue(waitFor("overview.version.title", "1.4 and 1 more are waiting for Apple"), "Nothing changed")
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// A SwiftUI text's words are its value; a button's are its label.
    private func text(of element: XCUIElement) -> String {
        [element.label, element.value as? String ?? ""].filter { !$0.isEmpty }.joined(separator: " ")
    }

    private func waitFor(_ identifier: String, _ words: String, timeout: TimeInterval = 10) -> Bool {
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
