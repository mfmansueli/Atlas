//
//  StoreVersionUITests.swift
//  AtlasUITests
//

import XCTest

/// The Store Page's two versions in their DEBUG scenes (board 106; Lumen
/// Journal, 1.3 on the App Store): starting the next one, what joins Review
/// & Push and when, the text people see now, and a version Apple has.
/// Nothing reaches Apple.
@MainActor
final class StoreVersionUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    // MARK: - On the App Store

    /// Starting 1.4 only opens it: Review & Push stays empty until its
    /// first text, and is empty again without it.
    func testStartingTheNextVersionQueuesNothingUntilItsFirstText() {
        app.launch(debugScene: "sp-live")
        let start = app.buttons["storePage.editForNext"]
        XCTAssertTrue(start.waitForExistence(timeout: 15))
        XCTAssertTrue(barSays("This is what people see now"))
        XCTAssertTrue(isSelected("live"))
        // Only to read: no field.
        XCTAssertTrue(element("storePage.readTexts").exists)
        XCTAssertFalse(element("storePage.input.subtitle").exists)

        start.click()
        XCTAssertTrue(start.waitForNonExistence(timeout: 5))
        XCTAssertTrue(barSays("You’re writing 1.4"))
        XCTAssertTrue(isSelected("next"))
        XCTAssertEqual(reviewCount(), 0)

        let subtitle = openField("subtitle")
        let before = text(of: subtitle)
        replace(subtitle, with: "Private diary and prompts")
        XCTAssertTrue(waitForReviewCount { $0 > 0 })
        XCTAssertTrue(element("storePage.liveText.subtitle").waitForExistence(timeout: 5), "What the App Store says is under it")
        XCTAssertEqual(element("sidebar.version").label, "Version 1.4, Not submitted yet")
        replace(subtitle, with: before)
        XCTAssertTrue(waitForReviewCount { $0 == 0 }, "Create version 1.4 leaves with its last text")
        XCTAssertEqual(element("sidebar.version").label, "Version 1.3, On the App Store")
    }

    /// The tabs change by a click, and the picker keeps its place.
    func testTheTabsShowEachVersion() {
        app.launch(debugScene: "sp-next")
        XCTAssertTrue(element("storePage.versionTabs").waitForExistence(timeout: 15))
        XCTAssertTrue(isSelected("next"))
        let picker = element("languageBar.picker")
        let place = picker.frame.origin
        tab("live").click()
        XCTAssertTrue(isSelected("live"))
        XCTAssertTrue(barSays("This is what people see now"))
        XCTAssertEqual(picker.frame.origin, place)
        XCTAssertTrue(tab("live").label.hasPrefix("On the App Store, 1.3, what people see"), tab("live").label)
        XCTAssertTrue(tab("next").label.hasPrefix("Next Version, 1.4, "), tab("next").label)
        tab("next").click()
        XCTAssertTrue(isSelected("next"))
    }

    /// On the App Store takes only Promotional Text, a change of its own,
    /// opened in place with Edit Now and put back with Undo.
    func testPromotionalTextChangesInTheVersionPeopleSee() {
        app.launch(debugScene: "sp-live")
        let edit = element("storePage.editPromotionalText")
        XCTAssertTrue(edit.waitForExistence(timeout: 15))
        edit.click()
        let input = element("storePage.input.promotionalText")
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        replace(input, with: "Weekly reflections are here.")
        XCTAssertTrue(waitForReviewCount { $0 == 1 })
        XCTAssertTrue(barSays("This is what people see now"), "It starts no version")
        XCTAssertTrue(app.buttons["storePage.editForNext"].exists)

        element("storePage.liveText.promotionalText.undo").click()
        XCTAssertTrue(waitForReviewCount { $0 == 0 })
        XCTAssertTrue(input.waitForNonExistence(timeout: 5))
        XCTAssertTrue(edit.exists)
    }

    /// Hebrew is only in 1.4: the App Store tab shows the page its speakers
    /// see, and Write It goes to 1.4.
    func testALanguageThatIsntOnTheAppStoreYet() {
        app.launch(debugScene: "sp-live-he")
        let write = app.buttons["storePage.writeLanguage"]
        XCTAssertTrue(write.waitForExistence(timeout: 15))
        XCTAssertTrue(barSays("Hebrew isn’t on the App Store yet"))
        XCTAssertFalse(text(of: element("storePage.text.name.value")).isEmpty)
        XCTAssertFalse(element("storePage.editPromotionalText").exists)
        write.click()
        XCTAssertTrue(isSelected("next"))
        XCTAssertTrue(element("storePage.input.name").waitForExistence(timeout: 5))
    }

    // MARK: - Next Version

    /// Under a changed text, what the App Store says, with one Undo.
    func testUndoPutsTheAppStoresTextBack() {
        app.launch(debugScene: "sp-changed")
        let line = element("storePage.liveText.subtitle")
        XCTAssertTrue(line.waitForExistence(timeout: 15))
        let live = text(of: element("storePage.liveText.subtitle.value"))
        element("storePage.liveText.subtitle.undo").click()
        XCTAssertTrue(line.waitForNonExistence(timeout: 5))
        XCTAssertEqual(text(of: element("storePage.input.subtitle")), live)
    }

    /// Tab leaves the Description for the field after it, and types nothing.
    func testTabLeavesATextArea() {
        app.launch(debugScene: "sp-next")
        let description = element("storePage.input.description")
        XCTAssertTrue(description.waitForExistence(timeout: 15))
        let before = text(of: description)
        description.click()
        app.typeKey(.tab, modifierFlags: [])
        app.typeText("diary")
        XCTAssertEqual(text(of: element("storePage.input.keywords")), "diary")
        XCTAssertEqual(text(of: description), before)
    }

    func testChangeNumberRenamesTheNextVersion() {
        app.launch(debugScene: "sp-next")
        let more = element("storePage.more")
        XCTAssertTrue(more.waitForExistence(timeout: 15))
        more.click()
        element("storePage.more.changeNumber").click()
        let number = app.textFields["storePage.newVersion.number"]
        XCTAssertTrue(number.waitForExistence(timeout: 5))
        XCTAssertEqual(number.value as? String, "1.4")
        replace(number, with: "2.0")
        app.buttons["storePage.newVersion.add"].click()
        XCTAssertTrue(number.waitForNonExistence(timeout: 5))
        XCTAssertTrue(barSays("You’re writing 2.0"))
        XCTAssertEqual(reviewCount(), 0)
    }

    /// 1.4 is in review: its texts are to read, and taking it back asks
    /// first; then it can change.
    func testAVersionInReviewIsTakenBackToEdit() {
        app.launch(debugScene: "sp-review")
        XCTAssertTrue(element("storePage.versionStrip").waitForExistence(timeout: 15))
        XCTAssertTrue(barSays("Apple is reviewing 1.4"))
        XCTAssertTrue(element("storePage.readTexts").exists)
        XCTAssertFalse(app.buttons["languageBar.acceptAll"].exists)
        let cancel = app.buttons["storePage.cancelSubmission"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 10))
        cancel.click()
        let confirm = app.buttons["overview.version.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 15))
        XCTAssertTrue(barSays("You’re writing 1.4"))
        XCTAssertTrue(element("storePage.input.subtitle").waitForExistence(timeout: 5))
    }

    func testAnApprovedVersionCanBeReleased() {
        app.launch(debugScene: "sp-pending")
        XCTAssertTrue(app.buttons["storePage.releaseNow"].waitForExistence(timeout: 15))
        XCTAssertTrue(barSays("Apple approved 1.4"))
        XCTAssertFalse(app.buttons["storePage.cancelSubmission"].exists)
    }

    /// Apple refuses the release: why, in the bar, and the button is back.
    func testARefusedReleaseSaysWhyInTheBar() {
        app.launch(debugScene: "sp-refused")
        let release = app.buttons["storePage.releaseNow"]
        XCTAssertTrue(release.waitForExistence(timeout: 15))
        release.click()
        let confirm = app.buttons["overview.version.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(element("storePage.versionError").waitForExistence(timeout: 10))
        XCTAssertTrue(release.exists)
        XCTAssertTrue(barSays("Apple approved 1.4"))
    }

    /// Only an app on more than one platform picks one.
    func testThePlatformIsPickedOnlyWithMoreThanOne() {
        app.launch(debugScene: "sp-platforms")
        XCTAssertTrue(element("storePage.versionTabs").waitForExistence(timeout: 15))
        XCTAssertTrue(element("storePage.platform").exists)
        app.terminate()
        app.launch(debugScene: "sp-next")
        XCTAssertTrue(element("storePage.versionTabs").waitForExistence(timeout: 15))
        XCTAssertFalse(element("storePage.platform").exists)
    }

    /// See Why opens the Overview, where Apple's answer is.
    func testARejectedVersionSaysWhy() {
        app.launch(debugScene: "sp-rejected")
        let why = app.buttons["storePage.seeWhy"]
        XCTAssertTrue(why.waitForExistence(timeout: 15))
        XCTAssertTrue(barSays("Apple rejected 1.4"))
        XCTAssertTrue(element("storePage.input.subtitle").exists, "It can change again")
        why.click()
        XCTAssertTrue(element("workspace.overview").waitForExistence(timeout: 5))
    }

    /// A Store Page that didn't load says so once, with Apple's own words
    /// only when asked for.
    func testAFailedLoadSaysItOnce() {
        app.launch(debugScene: "sp-error")
        XCTAssertTrue(element("storePage.loadError").waitForExistence(timeout: 15))
        XCTAssertFalse(element("storePage.error").exists)
        XCTAssertFalse(element("workspace.banner").exists)
        element("error.details.show").click()
        XCTAssertTrue(element("error.details").waitForExistence(timeout: 5))
    }

    func testTheFirstVersionHasNoTabs() {
        app.launch(debugScene: "sp-first")
        XCTAssertTrue(element("storePage.versionStrip").waitForExistence(timeout: 15))
        XCTAssertTrue(barSays("You’re writing 1.0, your first version"))
        XCTAssertFalse(element("storePage.versionTabs").exists)
        XCTAssertFalse(app.buttons["storePage.editForNext"].exists)
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func text(of element: XCUIElement) -> String {
        (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
    }

    private func tab(_ name: String) -> XCUIElement {
        element("storePage.versionTab.\(name)")
    }

    private func isSelected(_ name: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "selected == true"), object: tab(name))
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }

    /// The version bar's sentence starts with `title`.
    private func barSays(_ title: String) -> Bool {
        let predicate = NSPredicate(format: "value BEGINSWITH %@ OR label BEGINSWITH %@", title, title)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element("storePage.versionStatus"))
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }

    /// The English editor's field, opened from the coverage grid when the
    /// editor isn't on screen.
    private func openField(_ field: String) -> XCUIElement {
        let input = element("storePage.input.\(field)")
        if !input.waitForExistence(timeout: 3) { element("storePage.cell.en-US.\(field)").click() }
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        return input
    }

    private func replace(_ input: XCUIElement, with text: String) {
        input.click()
        input.typeKey("a", modifierFlags: .command)
        input.typeText(text)
    }

    /// The number on Review & Push, 0 when Up to date.
    private func reviewCount() -> Int {
        let value = app.buttons["workspace.reviewPushButton"].value as? String ?? ""
        return Int(value.prefix { $0.isNumber }) ?? 0
    }

    private func waitForReviewCount(_ matches: @escaping (Int) -> Bool) -> Bool {
        let predicate = NSPredicate { _, _ in matches(self.reviewCount()) }
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: 5) == .completed
    }
}
