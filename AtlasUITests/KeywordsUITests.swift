//
//  KeywordsUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 111: Check Words, from the Keywords field to a word added or
/// swapped, and Apple Ads connected with a made-up account. The search, the
/// scores and the key are the scene's own; nothing reaches Apple.
@MainActor
final class KeywordsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    // MARK: - Words

    func testCheckWordsOpensFromTheFieldAndGoesBack() {
        app.launch(debugScene: "nv-words")
        XCTAssertTrue(element("words.page").waitForExistence(timeout: 15))
        element("words.back").click()
        XCTAssertTrue(element("words.page").waitForNonExistence(timeout: 5))
        let check = app.buttons["storePage.checkWords"]
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        check.click()
        XCTAssertTrue(element("words.table").waitForExistence(timeout: 5))
        XCTAssertTrue(element("words.chip.mood").exists)
    }

    func testAWordAddedWaitsForReviewAndIsUndone() {
        app.launch(debugScene: "kw-pub")
        XCTAssertTrue(app.buttons["words.add"].waitForExistence(timeout: 15))
        XCTAssertFalse(element("words.chip.prompts").exists)
        app.buttons["words.add"].click()
        let field = app.textFields["words.try.word"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let add = app.buttons["words.try.add"]
        XCTAssertFalse(add.isEnabled)
        field.click()
        field.typeText("prompts")
        XCTAssertTrue(element("words.try.facts").waitForExistence(timeout: 10))
        attach("kw-addp")
        XCTAssertTrue(add.isEnabled)
        add.click()

        XCTAssertTrue(element("words.chip.prompts").waitForExistence(timeout: 5))
        let toast = element("toast")
        XCTAssertTrue(toast.waitForExistence(timeout: 5))
        XCTAssertTrue(waitForText("Added “prompts”. Nothing is sent yet.", in: element("toast.text")))
        toast.buttons["toast.undo"].click()
        XCTAssertTrue(element("words.chip.prompts").waitForNonExistence(timeout: 5))
    }

    func testAWordThatIsThereCantBeAddedAgain() {
        app.launch(debugScene: "kw-pub")
        XCTAssertTrue(app.buttons["words.add"].waitForExistence(timeout: 15))
        app.buttons["words.add"].click()
        let field = app.textFields["words.try.word"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.click()
        field.typeText("mood")
        XCTAssertTrue(element("words.try.fit").waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["words.try.add"].isEnabled)
        app.buttons["words.try.cancel"].click()
        XCTAssertTrue(field.waitForNonExistence(timeout: 5))
    }

    func testAnAcceptedSuggestionSwapsTheWord() {
        app.launch(debugScene: "nv-words-ads")
        let card = element("suggestion.card")
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        XCTAssertTrue(element("words.chip.memories").exists)
        attach("kw-sug")
        card.buttons["suggestion.accept"].click()
        XCTAssertTrue(element("words.chip.prompts").waitForExistence(timeout: 5))
        XCTAssertTrue(element("words.chip.memories").waitForNonExistence(timeout: 5))
        XCTAssertTrue(waitForText("Swapped “memories” for “prompts”. Nothing is sent yet.", in: element("toast.text")))
    }

    func testAnotherCountryShowsItsApps() {
        app.launch(debugScene: "kw-pub")
        XCTAssertTrue(app.buttons["words.changeCountry"].waitForExistence(timeout: 15))
        app.buttons["words.changeCountry"].click()
        let unitedStates = element("words.country.US")
        let search = app.textFields["words.country.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        XCTAssertTrue(unitedStates.waitForExistence(timeout: 5))
        search.click()
        search.typeText("jap")
        XCTAssertTrue(unitedStates.waitForNonExistence(timeout: 5))
        let japan = element("words.country.JP")
        XCTAssertTrue(japan.waitForExistence(timeout: 5))
        japan.click()
        app.buttons["words.country.show"].click()
        XCTAssertTrue(search.waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("words.countryNote").waitForExistence(timeout: 5))
        XCTAssertTrue(anyText(containing: "Japan").exists)
    }

    func testWhileAppleHasTheVersionWordsAreOnlyRead() {
        app.launch(debugScene: "kw-lock")
        XCTAssertTrue(element("words.locked").waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["words.add"].isEnabled)
        XCTAssertTrue(element("words.table").exists)
        attach("kw-lock")
    }

    // MARK: - Apple Ads

    func testAppleAdsConnectsAfterWrongIDs() {
        app.launch(debugScene: "kw-pub")
        let connect = app.buttons["words.connectAds"]
        XCTAssertTrue(connect.waitForExistence(timeout: 15))
        connect.click()
        let clientID = app.textFields["appleAds.clientID"]
        XCTAssertTrue(clientID.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["appleAds.copyKey"].exists)
        let submit = app.buttons["appleAds.connectButton"]
        XCTAssertFalse(submit.isEnabled)
        attach("kw-conn")
        fill("clientID", "SEARCHADS.wrong")
        fill("teamID", "SEARCHADS.example")
        fill("keyID", "example-key")
        XCTAssertTrue(submit.isEnabled)
        submit.click()
        XCTAssertTrue(element("appleAds.error").waitForExistence(timeout: 5))

        fill("clientID", "SEARCHADS.example")
        submit.click()
        XCTAssertTrue(clientID.waitForNonExistence(timeout: 5))
        XCTAssertTrue(connect.waitForNonExistence(timeout: 5))
        XCTAssertTrue(waitForText("It isn’t a number of searches.", in: element("words.table.text"), isWhole: false))
    }

    func testSettingsDisconnectsAppleAds() {
        app.launch(debugScene: "set-accounts-ads")
        let row = element("settings.appleAds")
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        let disconnect = app.buttons["settings.appleAds.disconnect"]
        for _ in 0..<10 where !disconnect.isHittable {
            app.scrollViews.element(boundBy: app.scrollViews.count - 1).scroll(byDeltaX: 0, deltaY: -160)
        }
        XCTAssertTrue(app.buttons["settings.appleAds.change"].exists)
        attach("set-accounts-ads")
        disconnect.click()
        // It asks first, saying what goes.
        XCTAssertTrue(anyText(containing: "This deletes the key and the three IDs from this Mac.").waitForExistence(timeout: 5))
        let dialog = app.sheets.firstMatch.exists ? app.sheets.firstMatch : app.dialogs.firstMatch
        dialog.buttons["Disconnect"].firstMatch.click()
        XCTAssertTrue(app.buttons["settings.appleAds.connect"].waitForExistence(timeout: 5))
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func anyText(containing text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "value CONTAINS %@ OR label CONTAINS %@", text, text)).firstMatch
    }

    private func fill(_ field: String, _ text: String) {
        let input = app.textFields["appleAds.\(field)"]
        input.click()
        input.typeKey("a", modifierFlags: .command)
        input.typeText(text)
    }

    private func waitForText(_ text: String, in element: XCUIElement, isWhole: Bool = true) -> Bool {
        let format = isWhole ? "value == %@ OR label == %@" : "value CONTAINS %@ OR label CONTAINS %@"
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: format, text, text), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
