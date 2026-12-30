//
//  LanguagePickerUITests.swift
//  AtlasUITests
//

import XCTest

/// README-DS §12, one picker, not tabs: the language picker in the Store
/// Page's version bar, its menu (Find a language focused when it opens,
/// filtering at once and keeping the groups, cleared when it closes), the
/// compact picker over Overview's App Store preview, and Screenshots' strip.
@MainActor
final class LanguagePickerUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// The picker sits in the version bar, with Accept All Languages, and
    /// says what's waiting here; no language tabs.
    func testTheStorePagePickerSaysWhatsWaitingHere() {
        app.launch(debugScene: "sp-cc")
        let bar = element("storePage.versionStrip")
        XCTAssertTrue(bar.waitForExistence(timeout: 10))
        let picker = bar.descendants(matching: .any)["languageBar.picker"]
        XCTAssertTrue(picker.exists, "The picker is in the bar")
        XCTAssertTrue(picker.label.hasPrefix("Language: English (U.S.). "), picker.label)
        XCTAssertTrue(picker.label.contains("suggestions here"), picker.label)
        XCTAssertTrue(bar.descendants(matching: .any)["languageBar.acceptAll"].exists)
        XCTAssertTrue(element("languageBar.previous").exists)
        XCTAssertTrue(element("languageBar.next").exists)
        attach("sp-picker")
    }

    func testFindALanguageFiltersAtOnceKeepsTheGroupsAndClearsOnClose() {
        app.launch(debugScene: "sp-cc")
        let picker = element("languageBar.picker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10))
        picker.click()

        let find = element("languageBar.menu.find")
        XCTAssertTrue(find.waitForExistence(timeout: 5))
        XCTAssertTrue(waitUntil { (find.value(forKey: "hasKeyboardFocus") as? Bool) == true }, "Find a language is focused when the menu opens")
        XCTAssertTrue(element("languageBar.menu.group.toReview").exists)
        XCTAssertTrue(element("languageBar.menu.en-US").exists)
        attach("sp-menu")

        app.typeText("ger")
        XCTAssertTrue(element("languageBar.menu.de-DE").waitForExistence(timeout: 5))
        XCTAssertTrue(element("languageBar.menu.en-US").waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("languageBar.menu.group.toReview").exists || element("languageBar.menu.group.upToDate").exists)
        attach("sp-menu-find")

        app.typeText("zzz")
        XCTAssertTrue(element("languageBar.menu.none").waitForExistence(timeout: 5))
        XCTAssertTrue(text(of: element("languageBar.menu.none")).hasPrefix("No language matches"))

        // Closing the menu clears it.
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(find.waitForNonExistence(timeout: 5))
        picker.click()
        XCTAssertTrue(find.waitForExistence(timeout: 5))
        XCTAssertTrue(element("languageBar.menu.en-US").exists)
        XCTAssertFalse(element("languageBar.menu.none").exists)
    }

    /// Choosing a language changes the editor and the picker together.
    func testChoosingALanguageFromTheMenuOpensIt() {
        app.launch(debugScene: "sp-cc")
        let picker = element("languageBar.picker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10))
        picker.click()
        let german = element("languageBar.menu.de-DE")
        XCTAssertTrue(german.waitForExistence(timeout: 5))
        german.click()
        XCTAssertTrue(element("languageBar.menu.find").waitForNonExistence(timeout: 5), "The menu closes")
        XCTAssertTrue(waitUntil { picker.label.hasPrefix("Language: German.") }, picker.label)
    }

    /// Screenshots has its languages in a strip of cards (board 94): the
    /// open one is selected, and a click on another opens it.
    func testScreenshotsHasAStripOfLanguagesInstead() {
        app.launch(debugScene: "shots-page")
        let german = element("screenshots.strip.de-DE")
        XCTAssertTrue(german.waitForExistence(timeout: 15))
        XCTAssertTrue(german.isSelected)
        XCTAssertTrue(german.label.contains("3 suggested"), german.label)
        XCTAssertFalse(element("languageBar.picker").exists)
        let french = element("screenshots.strip.fr-FR")
        french.click()
        XCTAssertTrue(waitUntil { french.isSelected })
        XCTAssertFalse(german.isSelected)
        attach("sh-strip")
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func text(of element: XCUIElement) -> String {
        (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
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
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
