//
//  AppleModelUITests.swift
//  AtlasUITests
//

import XCTest

/// "Apple, on this Mac" through the DEBUG scenes: chosen in Settings,
/// beside an assistant, on reviews and on Store Page. The model is canned.
@MainActor
final class AppleModelUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testBesideAnAssistantItsPartsAreSwitches() {
        app.launch(debugScene: "set-assistants-apple")
        XCTAssertTrue(app.buttons["settings.source.assistant"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["settings.source.assistant"].isSelected)
        XCTAssertTrue(element("settings.apple.replies").exists)
        XCTAssertTrue(element("settings.apple.summaries").exists)
        attach("set-assistants-apple")
    }

    func testChosenAloneItSaysWhatItLeavesOut() {
        app.launch(debugScene: "set-assistants-apple-only")
        XCTAssertTrue(app.buttons["settings.source.apple"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["settings.source.apple"].isSelected)
        XCTAssertFalse(element("settings.apple.replies").exists)
        attach("set-assistants-apple-only")
    }

    func testReviewsSayAppleWroteTheReply() {
        app.launch(debugScene: "rv-apple")
        let writer = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Apple, on this Mac")).firstMatch
        XCTAssertTrue(writer.waitForExistence(timeout: 15))
        attach("rv-apple")
    }

    func testStorePageWritesShortTexts() {
        app.launch(debugScene: "sp-apple")
        let write = app.buttons["appleTexts.write"]
        XCTAssertTrue(write.waitForExistence(timeout: 20))
        attach("sp-apple")
        write.click()
        XCTAssertTrue(write.waitForNonExistence(timeout: 10))
        attach("sp-apple-done")
    }

    func testStorePageNamesTheLanguagesLeftOut() {
        app.launch(debugScene: "sp-apple-lang")
        XCTAssertTrue(element("appleTexts.leftOut").waitForExistence(timeout: 20))
    }

    func testRemovingEverythingSaysWhatStays() {
        app.launch(debugScene: "set-privacy-remove")
        XCTAssertTrue(element("settings.privacy.removeAll.helper").waitForExistence(timeout: 15))
        XCTAssertTrue(element("settings.privacy.removeAll.assistants").exists)
        XCTAssertTrue(element("settings.privacy.removeAll.showHelper").exists)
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
