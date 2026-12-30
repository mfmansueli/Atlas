//
//  PromotedPurchasesUITests.swift
//  AtlasTests
//

import XCTest

/// Pricing → Promoted in the `pm-*` DEBUG scenes (Lumen; nothing leaves
/// the Mac): promoting with a picture, the order by keyboard, stopping,
/// what the app can do yet, and what the assistant made or suggested.
@MainActor
final class PromotedPurchasesUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testPromotingWaitsInReviewAndPush() {
        app.launch(debugScene: "pm-pick")
        XCTAssertTrue(element("pricing.promoted.promoteSheet").waitForExistence(timeout: 15))
        let family = app.buttons["pricing.promoted.choice.6450100009"].firstMatch
        XCTAssertTrue(family.waitForExistence(timeout: 5))
        XCTAssertFalse(family.isEnabled, "Apple hasn't approved it")
        XCTAssertTrue(element("pricing.promoted.picture.passed").waitForExistence(timeout: 5))

        app.buttons["pricing.promoted.sheet.add"].click()
        XCTAssertTrue(element("pricing.promoted.promoteSheet").waitForNonExistence(timeout: 5))
        XCTAssertTrue(says("Not pushed", in: annual))
        XCTAssertFalse(says("In review", in: annual), "A push only uploads the picture")
    }

    func testWithoutAPictureNothingCanBeAdded() {
        app.launch(debugScene: "pm-none")
        let add = app.buttons["pricing.promoted.add"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        add.click()
        XCTAssertTrue(element("pricing.promoted.promoteSheet").waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["pricing.promoted.sheet.add"].isEnabled)
        app.buttons["pricing.promoted.sheet.cancel"].click()
        XCTAssertTrue(element("pricing.promoted.empty").waitForExistence(timeout: 5))
    }

    func testTheKeyboardMovesARowAndUndoPutsItBack() {
        app.launch(debugScene: "pm-live")
        XCTAssertTrue(annual.waitForExistence(timeout: 15))
        XCTAssertTrue(says("1 of 2", in: annual))
        annual.click()
        app.typeKey(.downArrow, modifierFlags: .option)
        XCTAssertTrue(element("pricing.promoted.orderNotPushed").waitForExistence(timeout: 5))
        XCTAssertTrue(says("2 of 2", in: annual))
        element("pricing.promoted.undoOrder").click()
        XCTAssertTrue(element("pricing.promoted.orderNotPushed").waitForNonExistence(timeout: 5))
        XCTAssertTrue(says("1 of 2", in: annual))
    }

    func testStoppingLeavesWithThePushAndCanBeUndone() {
        app.launch(debugScene: "pm-stop-sheet")
        XCTAssertTrue(element("pricing.promoted.stopSheet").waitForExistence(timeout: 15))
        app.buttons["pricing.promoted.sheet.add"].click()
        let undo = element("pricing.promoted.row.6450100003.undo")
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertTrue(says("Leaves when you push", in: element("pricing.promoted.row.6450100003.text")))
        undo.click()
        XCTAssertTrue(undo.waitForNonExistence(timeout: 5))
    }

    func testTheQuestionAboutTheAppIsAskedOnce() {
        app.launch(debugScene: "pm-ask")
        XCTAssertTrue(element("pricing.promoted.support.question").waitForExistence(timeout: 15))
        element("pricing.promoted.support.notYet").click()
        XCTAssertTrue(element("pricing.promoted.support.missing").waitForExistence(timeout: 5))
        XCTAssertTrue(element("pricing.promoted.support.change").exists)
        XCTAssertTrue(says("Waiting for the app", in: annual))
        element("pricing.promoted.support.already").click()
        XCTAssertTrue(element("pricing.promoted.support.missing").waitForNonExistence(timeout: 5))
        XCTAssertTrue(says("On the App Store", in: annual))
    }

    func testARejectionNeverMakesUpAReason() {
        app.launch(debugScene: "pm-reject")
        XCTAssertTrue(annual.waitForExistence(timeout: 15))
        XCTAssertTrue(says("Apple rejected the picture.", in: annual))
        XCTAssertFalse(says("price", in: annual))
        XCTAssertTrue(element("pricing.promoted.row.6450100002.message").exists)
        XCTAssertTrue(app.buttons["pricing.promoted.row.6450100002.replace"].exists)
    }

    func testThePersonPicksOneOfTheAssistantsPictures() {
        app.launch(debugScene: "pm-choose")
        XCTAssertTrue(element("pricing.promoted.run").waitForExistence(timeout: 15))
        let add = app.buttons["pricing.promoted.sheet.add"]
        XCTAssertFalse(add.isEnabled)
        let pictures = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'pricing.promoted.run.picture.'"))
        XCTAssertEqual(pictures.count, 3)
        pictures.element(boundBy: 1).click()
        XCTAssertTrue(element("pricing.promoted.picture.passed").waitForExistence(timeout: 5))
        XCTAssertTrue(add.isEnabled)
    }

    /// Make the Picture… is Pro's: the chip before the click, the paywall
    /// after it, and buying ends where the picture is made.
    func testInFreeMakingThePictureGoesThroughThePaywall() {
        app.launchArguments = ["-AtlasDebugScene", "pm-reject", "-AtlasPro", "free", "-ApplePersistenceIgnoreState", "YES"]
        app.launch()
        let make = app.buttons["pricing.promoted.row.6450100002.make"]
        XCTAssertTrue(make.waitForExistence(timeout: 15))
        XCTAssertTrue(says("Part of Pro", in: make))
        // A picture of their own stays free.
        app.buttons["pricing.promoted.row.6450100002.replace"].click()
        XCTAssertTrue(element("pricing.promoted.editSheet").waitForExistence(timeout: 5))
        app.buttons["pricing.promoted.picture.make"].click()
        XCTAssertTrue(element("pricing.promoted.editSheet").waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("paywall.context.title").waitForExistence(timeout: 5))
        XCTAssertTrue(says("Purchase pictures are part of Pro", in: element("paywall.context.title")))
        app.buttons["paywall.close"].click()
        XCTAssertTrue(element("paywall.sheet").waitForNonExistence(timeout: 5))

        make.click()
        XCTAssertTrue(app.buttons["paywall.buy"].waitForExistence(timeout: 5))
        app.buttons["paywall.buy"].click()
        let finish = app.buttons["paywall.done.continue"]
        XCTAssertTrue(finish.waitForExistence(timeout: 10))
        XCTAssertEqual(finish.label, "Make the Picture…")
        finish.click()
        XCTAssertTrue(element("pricing.promoted.editSheet").waitForExistence(timeout: 5))
    }

    func testASuggestionJoinsTheListWhenAccepted() {
        app.launch(debugScene: "pm-suggest")
        let accept = app.buttons["pricing.promoted.suggestion.accept"].firstMatch
        XCTAssertTrue(accept.waitForExistence(timeout: 15))
        XCTAssertFalse(element("pricing.promoted.row.6450100001.text").exists)
        accept.click()
        let monthly = element("pricing.promoted.row.6450100001.text")
        XCTAssertTrue(monthly.waitForExistence(timeout: 5))
        XCTAssertTrue(says("Not pushed", in: monthly))
    }

    func testAtTwentyNoOtherCanBePromoted() {
        app.launch(debugScene: "pm-full")
        let another = app.buttons["pricing.promoted.another"]
        XCTAssertTrue(another.waitForExistence(timeout: 15))
        XCTAssertFalse(another.isEnabled)
    }

    // MARK: - Finding things

    private var annual: XCUIElement { element("pricing.promoted.row.6450100002.text") }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// A row's one label has its name, state, place and words.
    private func says(_ words: String, in element: XCUIElement) -> Bool {
        let deadline = Date.now.addingTimeInterval(3)
        repeat {
            let text = [element.label, element.value as? String ?? ""].joined(separator: " ")
            if text.localizedCaseInsensitiveContains(words) { return true }
            RunLoop.current.run(until: Date.now.addingTimeInterval(0.2))
        } while Date.now < deadline
        return false
    }
}
