//
//  AppleWaitUITests.swift
//  AtlasUITests
//

import XCTest

/// Apple asked for fewer requests (README-DS §35): the grey rows say why
/// it takes longer, and a long wait explains itself. DEBUG scenes set the
/// waits (`AppleWaitDebugScenes`; nothing leaves the Mac).
@MainActor
final class AppleWaitUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// A Plain button is a link to XCUITest.
    private var why: XCUIElement { app.descendants(matching: .any)["appleWait.why"].firstMatch }

    func testTheGreyRowsSayWhyItTakesLonger() {
        app.launch(debugScene: "wt-full")
        let skeleton = app.descendants(matching: .any)["reviews.loading"].firstMatch
        XCTAssertTrue(skeleton.waitForExistence(timeout: 15))
        XCTAssertEqual(skeleton.label, "Loading the reviews. Paused: Apple asked for fewer requests. Resumes in about a minute.")
        XCTAssertFalse(why.exists, "a short wait has nothing to press")
    }

    func testALongWaitExplainsItselfAndThePageStays() {
        app.launch(debugScene: "wt-long")
        XCTAssertTrue(why.waitForExistence(timeout: 15))
        XCTAssertFalse(app.descendants(matching: .any)["reviews.loading"].exists)
        why.click()
        let done = app.buttons["appleWait.done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["appleWait.accounts"].exists)
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
        XCTAssertTrue(why.exists)
    }
}
