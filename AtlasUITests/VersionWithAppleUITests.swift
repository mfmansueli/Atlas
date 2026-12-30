//
//  VersionWithAppleUITests.swift
//  AtlasUITests
//

import XCTest

/// The next version around the app in its DEBUG scenes (board 106): what
/// leaves the Autopilot bar while Apple has it, and Review & Push when App
/// Store Connect doesn't create it. Nothing reaches Apple.
@MainActor
final class VersionWithAppleUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// Suggest Texts and Translate write into the next version: they're
    /// there while it can change, and gone while Apple has it.
    func testSuggestTextsLeavesTheBarWhileAppleHasTheVersion() {
        let actions = app.buttons.matching(identifier: "autopilotBar.action")
        app.launch(debugScene: "sp-next")
        XCTAssertTrue(actions.firstMatch.waitForExistence(timeout: 15))
        app.terminate()

        app.launch(debugScene: "sp-review")
        XCTAssertTrue(element("storePage.versionStatus").waitForExistence(timeout: 15))
        XCTAssertTrue(contains("Apple is reviewing 1.4"))
        XCTAssertTrue(app.buttons["autopilotBar.field"].waitForExistence(timeout: 5))
        XCTAssertTrue(actions.firstMatch.waitForNonExistence(timeout: 5))
    }

    /// The App Store version's Promotional Text has its own heading beside
    /// the next version's row.
    func testTheLivePromotionalTextIsARowOfItsOwn() {
        app.launch(debugScene: "review-livetext")
        XCTAssertTrue(app.buttons["Push 4 Changes"].waitForExistence(timeout: 15))
        XCTAssertTrue(contains("Store Page · English (U.S.) · On the App Store"))
        XCTAssertTrue(contains("Create version 1.5"))
    }

    /// The version isn't created: its texts say they weren't sent, and can
    /// be retried.
    func testTextsWaitWhenTheVersionIsntCreated() {
        app.launch(debugScene: "push-version-refused")
        XCTAssertTrue(app.buttons["push.retryFailed"].waitForExistence(timeout: 20))
        XCTAssertTrue(contains("Version 1.5 wasn’t created, so this wasn’t sent."))
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func contains(_ text: String) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)).firstMatch
            .waitForExistence(timeout: 5)
    }
}
