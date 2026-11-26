//
//  ScreenshotsPreviewUITests.swift
//  AtlasUITests
//

import XCTest

/// Preview's sheet on the Screenshots page (board 93A), on the DEBUG
/// scenes: the App Store page with Now · Suggested, closed by Done, Esc or
/// Space, even while the switch has the keyboard focus.
@MainActor
final class ScreenshotsPreviewUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(_ scene: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launch(debugScene: scene)
        return app
    }

    private func subtitle(_ app: XCUIApplication) -> String {
        app.staticTexts["screenshots.preview.subtitle"].value as? String ?? ""
    }

    func testThePreviewShowsTheLanguageDeviceAndNow() {
        let app = launch("sh93-pv")
        let done = app.buttons["screenshots.preview.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 20))
        XCTAssertEqual(subtitle(app), "English (U.S.) · iPhone · as people see it now")
        XCTAssertTrue(app.descendants(matching: .any)["screenshots.preview.page"].exists)
        attach(app, "sh93-pv")
    }

    func testSuggestedSaysWithTheSuggestions() {
        let app = launch("sh93-pv")
        XCTAssertTrue(app.buttons["screenshots.preview.done"].waitForExistence(timeout: 20))
        let mode = app.descendants(matching: .any)["screenshots.preview.mode"]
        mode.radioButtons["Suggested"].click()
        XCTAssertEqual(subtitle(app), "English (U.S.) · iPhone · with the suggestions")
        attach(app, "sh93-pv-suggested")
    }

    func testSpaceClosesIt() {
        let app = launch("sh93-pv")
        let done = app.buttons["screenshots.preview.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 20))
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
    }

    func testSpaceClosesItAfterTheSwitchWasUsed() {
        let app = launch("sh93-pv")
        let done = app.buttons["screenshots.preview.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 20))
        app.descendants(matching: .any)["screenshots.preview.mode"].radioButtons["Now"].click()
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
    }

    func testEscClosesIt() {
        let app = launch("sh93-pv-de")
        let done = app.buttons["screenshots.preview.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 20))
        XCTAssertEqual(subtitle(app), "German · iPhone · as people see it now")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
    }

    func testDoneClosesIt() {
        let app = launch("sh93-pv-sug")
        let done = app.buttons["screenshots.preview.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 20))
        done.click()
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["screenshots.page.preview"].exists, "Back on the page")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
