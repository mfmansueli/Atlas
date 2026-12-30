//
//  OverviewPageUITests.swift
//  AtlasUITests
//

import XCTest

/// The rest of board 105's Overview: the three numbers and what Atlas still
/// checks, a number that isn't known yet, crashes, reading, Apple not
/// answering, nothing to do, and the two small sheets.
@MainActor
final class OverviewPageUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheNumbersSayWhatTheyMeanAndOpenAnalytics() {
        app.launch(debugScene: "ov-a")
        let downloads = app.buttons["overview.number.downloads"]
        XCTAssertTrue(downloads.waitForExistence(timeout: 15))
        XCTAssertEqual(downloads.label, "Downloads. 28. Half came from App Store search")
        XCTAssertTrue(element("overview.number.pageOpens").label.contains("Fell by half since the new screenshots"))
        XCTAssertTrue(element("overview.number.trials").label.contains("0 of 28"))
        XCTAssertTrue(says("overview.watch", "Atlas is still checking how the new screenshots did."))
        downloads.click()
        XCTAssertTrue(element("workspace.analytics").waitForExistence(timeout: 10))
    }

    /// The first days: a rate waits for enough downloads, never a 0%.
    func testARateWaitsForEnoughDownloads() {
        app.launch(debugScene: "ov-new")
        XCTAssertTrue(element("overview.number.pageOpens").waitForExistence(timeout: 15))
        XCTAssertEqual(element("overview.number.downloads").label, "Downloads. 3. Your first ones")
        for kind in ["pageOpens", "trials"] {
            let label = element("overview.number.\(kind)").label
            XCTAssertTrue(label.contains("Too early. Shows after about 20 downloads"), label)
        }
        attach("ov-new")
    }

    func testCrashesComeRightAfterTheVersion() {
        app.launch(debugScene: "ov-crash")
        let crashes = element("overview.stability")
        XCTAssertTrue(crashes.waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["overview.stability.pause"].exists)
        XCTAssertGreaterThan(crashes.frame.minY, element("overview.version.title").frame.minY)
        XCTAssertLessThan(crashes.frame.minY, element("overview.number.downloads").frame.minY)
        attach("ov-crash")
    }

    func testReadingShowsASkeleton() {
        app.launch(debugScene: "ov-load")
        let skeleton = element("overview.skeleton")
        XCTAssertTrue(skeleton.waitForExistence(timeout: 15))
        XCTAssertEqual(skeleton.label, "Loading the overview")
        XCTAssertFalse(element("overview.version.title").exists)
    }

    /// Apple didn't answer: what was read before stays, under one banner.
    func testAnErrorKeepsWhatWasRead() {
        app.launch(debugScene: "ov-err")
        XCTAssertTrue(element("overview.error").waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["overview.error.tryAgain"].exists)
        XCTAssertTrue(says("overview.version.title", "Answer 4 questions to submit 1.4"))
        attach("ov-err")
        app.terminate()

        app.launch(debugScene: "ov-err-first")
        XCTAssertTrue(element("overview.error").waitForExistence(timeout: 20))
        XCTAssertFalse(element("overview.version.title").exists, "Nothing is made up about a version that wasn’t read")
    }

    func testNothingToDoLeavesOutTheList() {
        app.launch(debugScene: "ov-quiet")
        XCTAssertTrue(says("overview.version.sentence", "Everyone gets it now. Nothing needs you.", timeout: 15))
        XCTAssertFalse(element("overview.later").exists)
        attach("ov-quiet")
    }

    // MARK: - Sheets

    func testTheLinkSheetWaitsForAnAddressThatOpens() {
        app.launch(debugScene: "ov-link")
        XCTAssertTrue(element("link.sheet").waitForExistence(timeout: 15))
        XCTAssertTrue(says("link.title", "Fix the Privacy Policy link"))
        XCTAssertTrue(says("link.status", "The page didn’t answer."))
        XCTAssertFalse(app.buttons["link.save"].isEnabled)
        attach("ov-link")
        app.buttons["link.cancel"].click()
        XCTAssertTrue(element("link.sheet").waitForNonExistence(timeout: 5))
    }

    func testThePastedMessageIsWhatStartsTheFixes() {
        app.launch(debugScene: "ov-rejected")
        let paste = app.buttons["overview.version.paste"]
        XCTAssertTrue(paste.waitForExistence(timeout: 15))
        paste.click()
        XCTAssertTrue(element("rejection.sheet").waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rejection.send"].isEnabled, "There's nothing to read yet")
        let message = element("rejection.message")
        message.click()
        message.typeText("Guideline 2.1: we couldn’t sign in with the demo account.")
        XCTAssertTrue(app.buttons["rejection.send"].isEnabled)
        attach("ov-message")
        app.buttons["rejection.cancel"].click()
        XCTAssertTrue(element("rejection.sheet").waitForNonExistence(timeout: 5))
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
