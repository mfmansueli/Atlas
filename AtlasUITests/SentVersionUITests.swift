//
//  SentVersionUITests.swift
//  AtlasUITests
//

import XCTest

/// The version on the pages beside the Store Page (board 106; Lumen Journal
/// 1.4 over 1.3): Screenshots and General once they went to Apple with it,
/// what waits, taking it back, and In-App Events that go with it. Nothing
/// reaches Apple.
@MainActor
final class SentVersionUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// Taking 1.4 back asks first; then the bar goes and the suggestions
    /// count again.
    func testScreenshotsInReviewAreTakenBackToChange() {
        app.launch(debugScene: "sh-review")
        XCTAssertTrue(says("versionBar.text", "Apple is reviewing 1.4", timeout: 15))
        XCTAssertTrue(says("versionBar.text", "3 suggestions and 20 new screenshots wait until then."))
        XCTAssertEqual(element("sidebar.version").label, "Version 1.4, In Review")
        XCTAssertFalse(element("sidebar.section.screenshots").label.contains("to review"), "What waits isn’t counted")
        XCTAssertFalse(element("sidebar.section.storePage").label.contains("to review"))
        attach("sh-review")

        app.buttons["versionBar.cancelSubmission"].click()
        let confirm = app.buttons["overview.version.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(element("versionBar").waitForNonExistence(timeout: 15))
        XCTAssertTrue(element("sidebar.section.screenshots").label.contains("to review"))
    }

    func testAnApprovedVersionIsReleasedFromScreenshots() {
        app.launch(debugScene: "sh-pending")
        XCTAssertTrue(says("versionBar.text", "Apple approved 1.4", timeout: 15))
        XCTAssertEqual(app.buttons["versionBar.releaseNow"].label, "Release 1.4 Now")
        XCTAssertFalse(app.buttons["versionBar.cancelSubmission"].exists)
        attach("sh-pending")
    }

    /// Accepted, and something else of the submission wasn't: See Why opens
    /// the Overview, where Apple's answer is.
    func testAnAcceptedVersionSaysWhyItWaits() {
        app.launch(debugScene: "sh-accepted")
        let why = app.buttons["versionBar.seeWhy"]
        XCTAssertTrue(why.waitForExistence(timeout: 15))
        why.click()
        XCTAssertTrue(element("workspace.overview").waitForExistence(timeout: 5))
    }

    /// A pushed App Preview Apple hasn't processed, or refused: its tile
    /// says so instead of where it is.
    func testAnAppPreviewAppleIsntDoneWithSaysSo() {
        for (scene, state) in [("sh-video-processing", "Apple is processing it"), ("sh-video-refused", "Apple couldn’t process it")] {
            app.launch(debugScene: scene)
            XCTAssertTrue(says("screenshots.page.appPreview.1", state, timeout: 15), scene)
            attach(scene)
            app.terminate()
        }
    }

    /// A version that can change, or none after the live one, has no bar.
    func testScreenshotsWithoutABar() {
        for scene in ["sh-live", "sh-editing", "sh-rejected", "sh-out"] {
            app.launch(debugScene: scene)
            XCTAssertTrue(element("workspace.screenshots").waitForExistence(timeout: 15), scene)
            XCTAssertFalse(element("versionBar").exists, scene)
            attach(scene)
            app.terminate()
        }
    }

    /// Copyright is the one thing Apple still takes.
    func testGeneralInReviewLocksAllButCopyright() {
        app.launch(debugScene: "in-review")
        XCTAssertTrue(says("versionBar.text", "Only Copyright can change now.", timeout: 15))
        XCTAssertTrue(element("appInformation.general.copyright").isEnabled)
        XCTAssertFalse(element("appInformation.general.primaryCategory").isEnabled)
        XCTAssertTrue(app.buttons["versionBar.cancelSubmission"].exists)
        attach("in-review")
    }

    func testEachStageOfAnEventThatGoesWithTheVersion() {
        // Nothing goes with a version before it's in its submission.
        for (scene, status) in [("ev-goes", "Ready to submit"), ("ev-sent", "Goes with 1.4"), ("ev-out", "On the App Store")] {
            app.launch(debugScene: scene)
            XCTAssertTrue(says("events.tile.event-mood", status, timeout: 15), scene)
            attach(scene)
            app.terminate()
        }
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
