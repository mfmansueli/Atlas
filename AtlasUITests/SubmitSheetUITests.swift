//
//  SubmitSheetUITests.swift
//  AtlasUITests
//

import XCTest

/// Everything in one review (board 107), on the `su-*` DEBUG scenes (Lumen
/// Journal 1.4 and four more things, nothing reaches Apple): the list and
/// its number, what goes without a version, what's inside a review, and
/// taking a rejected item out.
@MainActor
final class SubmitSheetUITests: XCTestCase {
    private var app: XCUIApplication!
    private let page = "submit.check.productPage.page-diary"

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheButtonCountsWhatGoesAndTheOverviewSaysIt() {
        app.launch(debugScene: "su-ready")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        let submit = element("submit.submit")
        XCTAssertTrue(submit.waitForExistence(timeout: 10))
        XCTAssertEqual(submit.label, "Submit 5 for Review")
        XCTAssertTrue(says("submit.note", "One answer for all 5"))
        let row = element(page)
        XCTAssertTrue(row.label.hasPrefix("Private diary, product page, selected"), row.label)
        attach("su-ready")

        row.click()
        XCTAssertTrue(says("submit.submit", "Submit 4 for Review"))
        XCTAssertTrue(row.label.contains("not selected. "), row.label)
        XCTAssertTrue(row.label.contains("Stays here. You can submit it later."), row.label)
        attach("su-less")
        row.click()
        submit.click()
        XCTAssertTrue(element("submit.sheet").waitForNonExistence(timeout: 20))
        XCTAssertTrue(says("overview.version.title", "1.4 and 4 more are waiting for Apple"))
        attach("su-sent")

        element("overview.version.inside").click()
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 10))
        XCTAssertTrue(says("submit.title", "With Apple now"))
        XCTAssertTrue(element("submit.cancelSubmission").exists)
        XCTAssertTrue(says("submit.note", "One answer for all 5"))
        attach("su-in")
    }

    /// 1.4 misses a text: the rest goes without it, from the Overview's row.
    func testWhatCanGoWithoutTheVersion() {
        app.launch(debugScene: "su-nover")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        XCTAssertTrue(says("submit.sentence", "These can go without a new version."))
        XCTAssertTrue(element("submit.group.notInThisOne").exists)
        XCTAssertFalse(element("submit.check.version.lumen-v14").isEnabled)
        XCTAssertTrue(says("submit.note", "Checked against 1.3"))
        XCTAssertEqual(element("submit.submit").label, "Submit 3 for Review")
        attach("su-nover")
        element("submit.close").click()
        XCTAssertTrue(element("submit.sheet").waitForNonExistence(timeout: 10))
        let row = element("overview.row.readyAlone")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        attach("su-nover-ov")
        row.click()
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 10))
    }

    /// The line never stops Submit; Show goes to the Overview's list.
    func testWhatAppleMayRejectIsSaidAndShown() {
        app.launch(debugScene: "su-risks")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        XCTAssertTrue(says("submit.caution", "Apple may reject 1.4 for 2 things"))
        XCTAssertTrue(element("submit.submit").isEnabled)
        attach("su-risks")
        element("submit.caution.button").click()
        XCTAssertTrue(element("submit.sheet").waitForNonExistence(timeout: 10))
        XCTAssertTrue(says("overview.version.title", "Fix 2 things before you submit 1.4"))
        attach("su-risks-ov")
    }

    func testBothReviewsTakenSaysWhatWaits() {
        app.launch(debugScene: "su-full")
        XCTAssertTrue(says("submit.title", "Next in line", timeout: 20))
        XCTAssertTrue(element("submit.group.withApple").exists)
        XCTAssertTrue(element("submit.group.waiting").exists)
        XCTAssertFalse(element("submit.submit").exists)
        attach("su-full")
    }

    /// 214 was refused while 212 is ready: it's in the list with Apple's
    /// codes in Details, and can't be chosen.
    func testABuildAppleRefusedSaysWhy() {
        app.launch(debugScene: "su-bld-refused")
        let refused = element("submit.upload.214")
        XCTAssertTrue(refused.waitForExistence(timeout: 20))
        XCTAssertTrue(refused.label.hasPrefix("1.4 (214). "), refused.label)
        XCTAssertTrue(refused.label.hasSuffix("Apple couldn’t process it"), refused.label)
        XCTAssertFalse(refused.isEnabled)
        XCTAssertTrue(element("submit.build.212").label.hasSuffix("1 warning from Apple"), element("submit.build.212").label)
        XCTAssertTrue(element("submit.use").isEnabled)
        attach("su-bld-refused")
        // The first Details is 212's warning, the second 214's.
        app.buttons.matching(identifier: "suggestion.details.toggle").element(boundBy: 1).click()
        XCTAssertTrue(says("suggestion.details", "90683 · Missing purpose string"))
        attach("su-bld-refused-details")
    }

    /// The rejected one is on top; taking it out asks first, and lets 1.4
    /// go on.
    func testARejectedItemIsTakenOut() {
        app.launch(debugScene: "su-reject")
        XCTAssertTrue(says("submit.title", "Apple rejected 1 of 5", timeout: 20))
        XCTAssertTrue(element("submit.fix").exists)
        attach("su-reject")
        element("submit.note.button").click()
        XCTAssertTrue(says("submit.title", "Take Mood Calendar out?"))
        attach("su-take")
        element("submit.takeOut").click()
        XCTAssertTrue(element("submit.sheet").waitForNonExistence(timeout: 20))
        XCTAssertTrue(says("overview.version.title", "Apple approved 1.4 and 3 more"))
        attach("su-out")
    }

    /// 1.5 is only in Atlas: the card and the sheet say so.
    func testAVersionThatIsOnlyInAtlas() {
        app.launch(debugScene: "su-draft")
        XCTAssertTrue(says("overview.version.title", "You’re writing 1.5", timeout: 20))
        XCTAssertEqual(element("overview.version.track").label, "Version 1.5, step by step")
        XCTAssertTrue(element("sidebar.version").label.hasPrefix("Version 1.5"), element("sidebar.version").label)
        XCTAssertTrue(element("overview.version.finish").exists)
        XCTAssertFalse(element("overview.version.submit").exists, "Nothing to submit before it's pushed")
        attach("su-draft")
    }

    /// At the smallest window only the list scrolls: the button stays.
    func testTheButtonStaysAtTheSmallestWindow() {
        app.launchArguments = ["-AtlasDebugScene", "su-ready", "-AtlasDebugWindowSize", "860x560", "-ApplePersistenceIgnoreState", "YES"]
        app.launch()
        let submit = element("submit.submit")
        XCTAssertTrue(submit.waitForExistence(timeout: 20))
        XCTAssertTrue(submit.isHittable)
        attach("su-ready-s")
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// A SwiftUI text's words are its value; a button's are its label.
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
