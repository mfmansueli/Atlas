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
        XCTAssertEqual(element("overview.row.whatsNew").label, "Write What’s New. Italian has none")
        XCTAssertFalse(element("overview.version.submit").exists, "What’s missing comes first")
        attach("rel-prep")
        element("overview.row.encryption").click()
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 10), "The Submit sheet asks the encryption question")
    }

    func testTheSheetSaysExactlyWhatIsMissingUntilItIsThere() {
        app.launch(debugScene: "rel-sheet")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        XCTAssertEqual(text(of: element("submit.title")), "Submit Lumen Journal 1.4 for App Review")
        XCTAssertEqual(text(of: element("submit.footer")), "To submit, add What’s New in Italian and answer the encryption question.")
        XCTAssertFalse(element("submit.submit").isEnabled)
        XCTAssertTrue(element("submit.encryption.needed").exists)
        XCTAssertFalse(element("submit.build.213").isEnabled, "A build Apple is still processing can’t be chosen")
        attach("rel-sheet")

        element("submit.whatsNew.accept.it").click()
        let footer = element("submit.footer")
        let needed = "To submit, answer the encryption question."
        let encryptionOnly = NSPredicate(format: "value == %@ OR label == %@", needed, needed)
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: encryptionOnly, object: footer)], timeout: 15), .completed, text(of: footer))
        element("submit.encryption.exempt").click()
        let submit = element("submit.submit")
        XCTAssertTrue(submit.isEnabled)
        // The accepted What's New isn't pushed yet: it goes with the submission.
        XCTAssertEqual(submit.label, "Push and Submit for Review")
        attach("rel-sheet-ok")
        submit.click()
        XCTAssertTrue(element("submit.sheet").waitForNonExistence(timeout: 20))
        XCTAssertTrue(waitFor("overview.version.title", "1.4 is waiting for Apple"))
    }

    /// Screenshots, App Review information, Age Rating and App Compliance
    /// each have their own mark and page: unanswered Age Rating questions
    /// keep Submit off, App Compliance is named without stopping it, and
    /// Open goes to the question.
    func testEachCheckHasItsOwnMarkAndPage() {
        app.launch(debugScene: "rel-sheet-blocked")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        let ageRating = element("submit.check.ageRating")
        XCTAssertTrue(ageRating.waitForExistence(timeout: 15))
        // The sheet reads App Information when nothing has yet.
        let missing = NSPredicate(format: "label BEGINSWITH %@", "Age Rating, missing.")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: missing, object: ageRating)], timeout: 20), .completed, ageRating.label)
        XCTAssertTrue(element("submit.check.appCompliance").label.hasPrefix("App Compliance, missing."), element("submit.check.appCompliance").label)
        XCTAssertTrue(element("submit.check.reviewInformation").label.hasPrefix("App Review information, ready."))
        XCTAssertTrue(element("submit.check.screenshots").exists)
        let footer = text(of: element("submit.footer"))
        XCTAssertTrue(footer.contains("Age Rating questions"), footer)
        XCTAssertFalse(footer.contains("App Compliance"), "App Compliance doesn't stop Submit: \(footer)")
        XCTAssertFalse(element("submit.submit").isEnabled)
        attach("rel-sheet-blocked")

        element("submit.check.ageRating.open").click()
        XCTAssertTrue(element("submit.sheet").waitForNonExistence(timeout: 10))
        XCTAssertTrue(element("appInformation.ageRating").waitForExistence(timeout: 15))
    }

    /// A build uploaded after the app was opened shows: the sheet reads
    /// the builds when it opens, every minute after, and on Check Again.
    func testTheSheetLooksForNewBuilds() {
        app.launch(debugScene: "rel-sheet")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 15))
        XCTAssertTrue(element("submit.build.212").waitForExistence(timeout: 5))
        let checkAgain = element("submit.checkBuilds")
        XCTAssertTrue(checkAgain.waitForExistence(timeout: 10), "Reading the builds on opening ends with Check Again")
        checkAgain.click()
        XCTAssertTrue(checkAgain.waitForExistence(timeout: 10))
        XCTAssertTrue(element("submit.build.212").exists)
    }

    func testChangesNotPushedYetGoWithTheSubmission() {
        app.launch(debugScene: "rel-sheet-push")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        let push = element("submit.pushChanges")
        XCTAssertTrue(push.exists)
        XCTAssertTrue(text(of: push).contains("Push 4 changes with this submission"), text(of: push))
        attach("rel-sheet-push")
    }

    func testWaitingForReviewCanBeCanceled() {
        app.launch(debugScene: "rel-wait")
        XCTAssertTrue(waitFor("overview.version.title", "1.4 is waiting for Apple", timeout: 15))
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
        XCTAssertTrue(waitFor("overview.version.title", "1.4 is waiting for Apple"), "Nothing changed")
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
