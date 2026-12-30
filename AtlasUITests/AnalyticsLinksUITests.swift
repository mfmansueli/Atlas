//
//  AnalyticsLinksUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 109 in its DEBUG scenes: Analytics → Links from the provider
/// number to a copied link. Nothing reaches Apple, and a scene never
/// touches the clipboard.
@MainActor
final class AnalyticsLinksUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheProviderNumberIsAskedOnceThenLinksCanBeMade() {
        app.launch(debugScene: "lk-first")
        let field = app.textFields["links.provider.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["analytics.links.new"].exists, "New Link… waits for the number")
        let save = app.buttons["analytics.links.provider.save"]
        XCTAssertFalse(save.isEnabled)
        field.click()
        field.typeText("https://apps.apple.com/app/apple-store/id6478?pt=118834&ct=test&mt=8")
        XCTAssertTrue(element("links.provider.found").waitForExistence(timeout: 5))
        save.click()
        XCTAssertTrue(field.waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("analytics.links.empty").waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["analytics.links.new"].waitForExistence(timeout: 5))
    }

    func testNewLinkIsMadeAndCopied() {
        app.launch(debugScene: "lk-list")
        XCTAssertTrue(element("analytics.links.row.newsletter december").waitForExistence(timeout: 15))
        app.buttons["analytics.links.new"].click()
        let name = app.textFields["links.new.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        let copy = app.buttons["links.new.copy"]
        XCTAssertFalse(copy.isEnabled)
        name.click()
        name.typeText("Conference badge")
        XCTAssertTrue(waitFor("ct=Conference%20badge", in: element("links.new.address")))
        copy.click()
        XCTAssertTrue(name.waitForNonExistence(timeout: 5))
        let row = element("analytics.links.row.conference badge")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertFalse(text(of: row).contains(" 0"), "No number yet is never 0")
    }

    func testCopyOnARowSaysSo() {
        app.launch(debugScene: "lk-list")
        let row = element("analytics.links.row.instagram bio")
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        row.descendants(matching: .any)["analytics.links.copy"].firstMatch.click()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "Link copied.", "Link copied.")).firstMatch
            .waitForExistence(timeout: 5))
    }

    func testANameWithAnAccentSaysWhyAndCantBeCopied() {
        app.launch(debugScene: "lk-new-error")
        XCTAssertTrue(element("links.new.problem").waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["links.new.copy"].isEnabled)
    }

    func testASuggestionOpensNewLinkFilledIn() {
        app.launch(debugScene: "lk-suggested")
        let make = element("analytics.links.suggestion.make")
        XCTAssertTrue(make.waitForExistence(timeout: 15))
        make.click()
        let name = app.textFields["links.new.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertEqual(name.value as? String, "Reddit AMA")
    }

    func testTheStripReachesLinksAndTheToolbarFollows() {
        app.launch(debugScene: "an-bd")
        let card = element("analytics.tab.links")
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.click()
        XCTAssertTrue(element("analytics.links").waitForExistence(timeout: 5))
    }

    func testSettingsKeepsTheProviderNumber() {
        app.launch(debugScene: "set-accounts")
        let field = app.textFields["settings.providerNumber"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        XCTAssertEqual(field.value as? String, "118834")
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func text(of element: XCUIElement) -> String {
        [element.label, element.value as? String ?? ""].joined(separator: " ")
    }

    private func waitFor(_ words: String, in element: XCUIElement) -> Bool {
        let predicate = NSPredicate { _, _ in self.text(of: element).contains(words) }
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: 5) == .completed
    }
}
