//
//  WatchSizeUITests.swift
//  AtlasUITests
//

import XCTest

/// Changing the Apple Watch size and going back (board 118), on the scenes
/// in `WatchSizeDebugScenes`: a simulated App Store Connect, so nothing
/// leaves the Mac.
@MainActor
final class WatchSizeUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheSizeSheetImportsCapturesForTheNewSize() {
        app.launch(debugScene: "ws-size")
        XCTAssertTrue(element("screenshots.watchSize").waitForExistence(timeout: 20))
        let inUse = element("screenshots.watchSize.396x484")
        XCTAssertTrue(inUse.waitForExistence(timeout: 5))
        XCTAssertEqual(inUse.label, "396 by 484 pixels, in use")
        let importCaptures = app.buttons["screenshots.watchSize.import"]
        XCTAssertTrue(importCaptures.isEnabled, "A new size is chosen")
        inUse.click()
        XCTAssertFalse(importCaptures.isEnabled, "It's the one in use")

        element("screenshots.watchSize.422x514").click()
        importCaptures.click()
        XCTAssertTrue(element("screenshots.watchSize").waitForNonExistence(timeout: 5))
    }

    func testKeepTheOldSizeCanBeUndone() {
        app.launch(debugScene: "ws-page")
        let note = element("screenshots.watchSize.note")
        XCTAssertTrue(note.waitForExistence(timeout: 20))
        element("screenshots.watchSize.keepOld").click()
        XCTAssertTrue(note.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Kept 396 × 484 px. The new screenshots won’t be pushed."].waitForExistence(timeout: 5))
        app.buttons["toast.undo"].click()
        XCTAssertTrue(note.waitForExistence(timeout: 5))
    }

    func testReviewShowsBothSizesInOneGroup() {
        app.launch(debugScene: "ws-rp")
        XCTAssertTrue(element("review.shots.swap").waitForExistence(timeout: 20))
        XCTAssertTrue(element("review.shots.orderNote").exists)
        XCTAssertTrue(app.buttons["Push 15 Images"].exists, "The old set isn't counted again")
    }

    func testRestoringPutsEveryLanguageInReview() {
        app.launch(debugScene: "ws-rs")
        XCTAssertTrue(element("restore.sheet").waitForExistence(timeout: 20))
        let restore = app.buttons["restore.queue"]
        XCTAssertTrue(restore.waitForExistence(timeout: 10))
        XCTAssertEqual(restore.label, "Restore 15 Screenshots")
        XCTAssertFalse(element("restore.lost").exists)
        restore.click()
        XCTAssertTrue(app.staticTexts["15 old screenshots are in Review & Push. Nothing was pushed."].waitForExistence(timeout: 20))
        XCTAssertTrue(element("review.sheet").waitForNonExistence(timeout: 5))
    }

    func testRestoringSaysWhichChangesAreLost() {
        app.launch(debugScene: "ws-rse")
        XCTAssertTrue(element("restore.lost").waitForExistence(timeout: 20))
        XCTAssertEqual(app.buttons["restore.queue"].label, "Restore Anyway")
        element("restore.seeLost").click()
        XCTAssertTrue(element("restore.sheet").waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("review.sheet").exists, "See Them… opens To Push")
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }
}
