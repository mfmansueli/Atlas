//
//  OwnKeyUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 113 through the DEBUG scenes: Connect with a team key or your own,
/// what an own key can't do, who writes the suggestions, and a page Apple
/// refused. Canned checks, keys in memory, no App Store Connect.
@MainActor
final class OwnKeyUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testMyOwnKeyNeedsNoIssuerID() {
        app.launch(debugScene: "co-key")
        XCTAssertTrue(element("connect.keyKind").waitForExistence(timeout: 15))
        XCTAssertTrue(app.textFields["connect.issuerIDField"].exists)
        app.radioButtons["My own key"].click()
        XCTAssertTrue(app.textFields["connect.issuerIDField"].waitForNonExistence(timeout: 5))
        attach("co-mine")
    }

    func testAnOwnKeySaysItsLimitsThenAsksWhoWrites() {
        app.launch(debugScene: "co-mineok")
        let connect = app.buttons["connect.connectButton"]
        XCTAssertTrue(connect.waitForExistence(timeout: 15))
        connect.click()
        XCTAssertTrue(element("setup.limits.view").waitForExistence(timeout: 10))
        attach("co-limits")
        app.buttons["setup.continue"].click()
        XCTAssertTrue(element("setup.writer.view").waitForExistence(timeout: 5))
        attach("co-pick")
    }

    func testATeamKeyGoesStraightToWhoWrites() {
        app.launch(debugScene: "co-keyok")
        let connect = app.buttons["connect.connectButton"]
        XCTAssertTrue(connect.waitForExistence(timeout: 15))
        connect.click()
        XCTAssertTrue(element("setup.writer.view").waitForExistence(timeout: 10))
        XCTAssertFalse(element("setup.limits.view").exists)
    }

    func testChoosingAnAPIKeyAsksForIt() {
        app.launch(debugScene: "co-pick")
        XCTAssertTrue(app.buttons["setup.writer.assistant"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["setup.writer.assistant"].isSelected)
        app.buttons["setup.writer.apiKey"].click()
        XCTAssertTrue(app.secureTextFields["setup.writer.key"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["setup.continue"].isEnabled)
    }

    func testAppleCantBeChosenWhereItCantRun() {
        app.launch(debugScene: "co-noai")
        XCTAssertTrue(app.buttons["setup.writer.apple"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["setup.writer.apple"].isEnabled)
        attach("co-noai")
    }

    func testWhileAppleGetsReadyYouCanContinue() {
        app.launch(debugScene: "co-load")
        XCTAssertTrue(app.buttons["setup.writer.apple"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["setup.writer.apple"].label.contains("Getting ready"))
        XCTAssertTrue(app.buttons["setup.continue"].isEnabled)
        attach("co-load")
    }

    func testARefusedPageOffersATeamKeyAndStaysInTheSidebar() {
        app.launch(debugScene: "co-refused")
        XCTAssertTrue(element("needsTeamKey.nominations").waitForExistence(timeout: 15))
        XCTAssertTrue(element("sidebar.section.nominations").exists)
        attach("co-refused")
        element("needsTeamKey.addTeamKey").click()
        XCTAssertTrue(app.textFields["connect.issuerIDField"].waitForExistence(timeout: 5), "The sheet opens on a team key")
    }

    func testSubscriptionsNeedATeamKey() {
        app.launch(debugScene: "co-an")
        XCTAssertTrue(element("needsTeamKey.subscriptions").waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["needsTeamKey.copyMessage"].exists)
        attach("co-an")
    }

    func testAPageThatCantChangeIsStillThere() {
        app.launch(debugScene: "co-readonly")
        XCTAssertTrue(element("ownKey.readOnly").waitForExistence(timeout: 15))
        XCTAssertFalse(element("needsTeamKey.subscriptionPricing").exists)
        attach("co-readonly")
    }

    func testAccountsSaysItsYourOwnKey() {
        app.launch(debugScene: "set-accounts-own")
        XCTAssertTrue(element("settings.addTeamKey").waitForExistence(timeout: 15))
        attach("set-accounts-own")
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
