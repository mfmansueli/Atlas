//
//  HeaderAndSearchUITests.swift
//  AtlasUITests
//

import XCTest

/// Header and Search (board 94) through the DEBUG scenes in
/// `Shots94ArtDebugScenes`: the open language large, "In every
/// language", and Copy to Other Languages….
@MainActor
final class HeaderAndSearchUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// French has none: "No header", and Copy from English (U.S.)….
    func testALanguageWithoutArtworkOffersToCopyFromThePrimary() {
        app.launch(debugScene: "sh94-art-fr")
        let copy = app.buttons["screenshots.headerAndSearch.copy"]
        XCTAssertTrue(copy.waitForExistence(timeout: 30))
        XCTAssertEqual(copy.title.isEmpty ? copy.label : copy.title, "Copy from English (U.S.)…")
        // The tile speaks for what it shows.
        XCTAssertTrue(element("screenshots.artwork.header.image").label.hasSuffix("None"), element("screenshots.artwork.header.image").label)
        let row = element("screenshots.headerAndSearch.row.fr-FR.state")
        XCTAssertTrue(text(of: row).contains("Shown above"), text(of: row))
    }

    /// The sheet copies to the checked languages: they read New · not pushed
    /// in "In every language".
    func testCopyingMarksEachLanguageNotPushed() {
        app.launch(debugScene: "sh94-art-copy")
        let sheet = element("screenshots.artworkCopy")
        XCTAssertTrue(sheet.waitForExistence(timeout: 30))
        XCTAssertTrue(text(of: element("screenshots.artworkCopy.title")).contains("Use the English (U.S.) Artwork in Other Languages"))
        XCTAssertTrue(text(of: element("screenshots.artworkCopy.summary")).contains("4 languages selected"))
        app.buttons["screenshots.artworkCopy.copy"].click()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10))
        let french = element("screenshots.headerAndSearch.row.fr-FR.state")
        let copied = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS 'New · not pushed'"), object: french)
        XCTAssertEqual(XCTWaiter().wait(for: [copied], timeout: 20), .completed, text(of: french))
    }

    /// Open on a row shows that language at the top.
    func testOpenShowsThatLanguageAbove() {
        app.launch(debugScene: "sh94-art")
        let open = app.buttons["screenshots.headerAndSearch.row.de-DE.open"]
        XCTAssertTrue(open.waitForExistence(timeout: 30))
        open.click()
        let german = element("screenshots.headerAndSearch.row.de-DE.state")
        let shown = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS 'Shown above'"), object: german)
        XCTAssertEqual(XCTWaiter().wait(for: [shown], timeout: 10), .completed, text(of: german))
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func text(of element: XCUIElement) -> String {
        [element.label, element.value as? String ?? ""].filter { !$0.isEmpty }.joined(separator: " ")
    }
}
