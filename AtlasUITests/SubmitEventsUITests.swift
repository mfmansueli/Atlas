//
//  SubmitEventsUITests.swift
//  AtlasUITests
//

import XCTest

/// The Submit sheet's In-App Events in their DEBUG scenes (Lumen Journal
/// 1.4 with its Mood Calendar event, nothing reaches Apple): an event App
/// Store Connect would refuse waits at the top with its one fix while the
/// rest can go, and what the deep link check found is a caution.
@MainActor
final class SubmitEventsUITests: XCTestCase {
    private var app: XCUIApplication!
    private let mood = "event.event-mood"

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// Alba 1.2.0: three events without a deep link made App Store Connect
    /// refuse the whole submission. Now 1.4 goes without it.
    func testAnEventWithoutADeepLinkWaitsAndTheRestCanGo() {
        app.launch(debugScene: "rel-sheet-ev-missing")
        XCTAssertTrue(element("submit.sheet").waitForExistence(timeout: 20))
        let row = element("submit.check.\(mood)")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertFalse(row.isEnabled, "It can’t be checked until it’s fixed")
        XCTAssertTrue(element("submit.group.problems").exists)
        XCTAssertTrue(element("submit.row.\(mood).button").exists)
        XCTAssertTrue(text(of: element("submit.sentence")).contains("2 need something first."), text(of: element("submit.sentence")))
        // The winter challenge misses its link too.
        XCTAssertEqual(text(of: element("submit.footer")), "2 others can go later.")
        XCTAssertTrue(element("submit.submit").isEnabled)
        attach("rel-sheet-ev-missing")
    }

    func testFixOpensTheEventsPage() {
        app.launch(debugScene: "rel-sheet-ev-missing")
        let fix = element("submit.row.\(mood).button")
        XCTAssertTrue(fix.waitForExistence(timeout: 20))
        fix.click()
        XCTAssertTrue(element("submit.sheet").waitForNonExistence(timeout: 10))
        XCTAssertTrue(element("events.details").waitForExistence(timeout: 15))
        XCTAssertTrue(element("events.review.deepLink").exists)
    }

    func testALinkTheProjectDoesntClaimWaitsToo() {
        app.launch(debugScene: "rel-sheet-ev-unclaimed")
        let row = element("submit.check.\(mood)")
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        XCTAssertFalse(row.isEnabled)
        XCTAssertTrue(row.label.contains("Lumen Journal doesn’t open lumen:// links yet"), row.label)
        attach("rel-sheet-ev-unclaimed")
    }

    func testAnOlderBuildThanTheCheckedOneIsACaution() {
        app.launch(debugScene: "rel-sheet-ev-older")
        let row = element("submit.check.\(mood)")
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        XCTAssertTrue(row.isEnabled)
        XCTAssertTrue(row.label.contains("Build 211 is older than the build where Lumen Journal opens these links (212)."), row.label)
        XCTAssertTrue(element("submit.submit").isEnabled)
        attach("rel-sheet-ev-older")
    }

    func testACheckThatFailedWarnsButLetsItGo() {
        app.launch(debugScene: "rel-sheet-ev-fails")
        let row = element("submit.check.\(mood)")
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        XCTAssertTrue(row.label.contains("Claude Code found that Lumen Journal doesn’t open its deep link yet."), row.label)
        XCTAssertTrue(element("submit.submit").isEnabled)
        attach("rel-sheet-ev-fails")
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// A SwiftUI text's words are its value; a button's are its label.
    private func text(of element: XCUIElement) -> String {
        [element.label, element.value as? String ?? ""].filter { !$0.isEmpty }.joined(separator: " ")
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
