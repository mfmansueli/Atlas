//
//  AppTagsUITests.swift
//  AtlasUITests
//

import XCTest

/// App Tags (board 108) through the DEBUG scenes (sample tags, simulated
/// App Store Connect; nothing leaves the Mac): the switches with Undo, a
/// suggestion, the last tag shown, no tags, an error, and Review & Push.
@MainActor
final class AppTagsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testHidingATagWaitsInReviewAndCanBeUndone() {
        app.launch(debugScene: "tg-list")
        let meditation = tagSwitch("tag-meditation")
        XCTAssertTrue(meditation.waitForExistence(timeout: 15))
        XCTAssertEqual(meditation.label, "Meditation, shown on the App Store")
        XCTAssertEqual(text(of: element("appInformation.tagsSummary")), "5 tags")
        XCTAssertTrue(element("appTags.preview").exists)
        attach("tg-list")

        meditation.click()
        XCTAssertTrue(waitUntil { meditation.label == "Meditation, hidden on the App Store" }, meditation.label)
        XCTAssertTrue(element("appTags.notPushed.tag-meditation").exists)
        XCTAssertEqual(text(of: element("toast.text")), "Meditation will be hidden. Nothing is sent yet.")
        XCTAssertEqual(text(of: element("appInformation.tagsSummary")), "4 of 5 shown")

        app.buttons["toast.undo"].click()
        XCTAssertTrue(waitUntil { meditation.label == "Meditation, shown on the App Store" }, meditation.label)
        XCTAssertFalse(element("appTags.notPushed.tag-meditation").exists)
    }

    func testASuggestionIsAcceptedOnItsRow() {
        app.launch(debugScene: "tg-sug")
        let row = element("appTags.row.tag-meditation")
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        let card = element("appInformation.suggestions.appTags.Meditation")
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["suggestion.useAndEdit"].exists, "A state has nothing to edit")
        attach("tg-sug")
        app.buttons["suggestion.accept"].click()
        XCTAssertTrue(waitUntil { self.tagSwitch("tag-meditation").label == "Meditation, hidden on the App Store" })
        XCTAssertTrue(element("appTags.notPushed.tag-meditation").exists)
        // The card stays, saying it was accepted, with Undo.
        XCTAssertTrue(app.buttons["suggestion.accept"].waitForNonExistence(timeout: 5))
    }

    func testTheLastTagShownIsLocked() {
        app.launch(debugScene: "tg-one")
        let journaling = tagSwitch("tag-journaling")
        XCTAssertTrue(journaling.waitForExistence(timeout: 15))
        XCTAssertFalse(journaling.isEnabled)
        XCTAssertEqual(journaling.label, "Journaling, shown. The last tag can’t be hidden")
        XCTAssertTrue(element("appTags.last").exists)

        // Showing another one frees it.
        tagSwitch("tag-mood").click()
        XCTAssertTrue(waitUntil { journaling.isEnabled })
        XCTAssertFalse(element("appTags.last").exists)
    }

    func testNoTagsLeaveNothingToDo() {
        app.launch(debugScene: "tg-none")
        let empty = NSPredicate(format: "value == %@ OR label == %@", "No tags yet", "No tags yet")
        XCTAssertTrue(app.descendants(matching: .any).matching(empty).firstMatch.waitForExistence(timeout: 15))
        XCTAssertFalse(element("appTags.preview").exists)
        XCTAssertFalse(element("appInformation.tagsSummary").exists)
    }

    func testAnErrorOffersToTryAgainAndLeavesTheOtherPages() {
        app.launch(debugScene: "tg-error")
        XCTAssertTrue(app.buttons["appInformation.appTags.retry"].waitForExistence(timeout: 15))
        element("appInformation.page.general").click()
        XCTAssertTrue(element("appInformation.general").waitForExistence(timeout: 5))
    }

    func testAKeyAppleRefusedLeavesTheStrip() {
        app.launch(debugScene: "tg-key")
        XCTAssertTrue(element("needsTeamKey.appInformation.appTags").waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["needsTeamKey.copyMessage"].exists)
        XCTAssertTrue(element("appInformation.page.general").exists)
    }

    func testReviewSaysAppleMayChangeTheTags() {
        app.launch(debugScene: "tg-rp-texts")
        XCTAssertTrue(app.staticTexts["Apple may change the tags."].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Hide Meditation in the United States"].exists)
        attach("tg-rp-texts")
    }

    /// Under a 760 pt page there's only room for the list.
    func testTheNarrowWindowDropsThePreview() {
        app.launchArguments = ["-AtlasDebugScene", "tg-list", "-AtlasDebugWindowSize", "860x560", "-ApplePersistenceIgnoreState", "YES"]
        app.launch()
        XCTAssertTrue(tagSwitch("tag-meditation").waitForExistence(timeout: 15))
        XCTAssertFalse(element("appTags.preview").exists)
        XCTAssertTrue(app.windows.firstMatch.frame.contains(tagSwitch("tag-meditation").frame))
    }

    // MARK: - Helpers

    /// SwiftUI's small switches are checkboxes to macOS.
    private func tagSwitch(_ id: String) -> XCUIElement { app.checkBoxes["appTags.switch.\(id)"] }

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier] }

    /// A SwiftUI `Text` exposes its string as its value on macOS, not its
    /// label.
    private func text(of element: XCUIElement) -> String {
        guard element.waitForExistence(timeout: 5) else { return "" }
        return (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
    }

    private func waitUntil(timeout: TimeInterval = 5, _ condition: () -> Bool) -> Bool {
        let deadline = Date.now.addingTimeInterval(timeout)
        while Date.now < deadline {
            if condition() { return true }
            RunLoop.current.run(until: .now.addingTimeInterval(0.2))
        }
        return condition()
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
