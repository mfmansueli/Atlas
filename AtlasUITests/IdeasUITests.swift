//
//  IdeasUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 121: Ideas from Apple, from an empty tab to a word added and one
/// swapped for another. The ideas and the scores are the scene's own;
/// nothing reaches Apple.
@MainActor
final class IdeasUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testAnIdeaIsAddedAndUndone() {
        app.launch(debugScene: "id-on")
        let notebook = element("words.idea.notebook")
        XCTAssertTrue(notebook.waitForExistence(timeout: 15))
        XCTAssertTrue(element("words.category").exists)
        attach("id-on")
        clickAction(of: notebook)
        XCTAssertTrue(element("words.chip.notebook").waitForExistence(timeout: 5))
        XCTAssertTrue(waitForText("Added “notebook”. Nothing is sent yet.", in: element("toast.text")))
        XCTAssertTrue(waitForText("97 of 100", in: element("words.count")))
        attach("id-added")
        element("toast").buttons["toast.undo"].click()
        XCTAssertTrue(element("words.chip.notebook").waitForNonExistence(timeout: 5))
    }

    func testMakeRoomSwapsOneWordForAnother() {
        app.launch(debugScene: "id-near")
        XCTAssertTrue(element("words.ideas.room").waitForExistence(timeout: 15))
        attach("id-near")
        clickAction(of: element("words.idea.notebook"))
        let swap = app.buttons["words.room.swap"]
        XCTAssertTrue(swap.waitForExistence(timeout: 5))
        element("words.room.memories").click()
        XCTAssertTrue(waitForText("Fits: 96 of 100", in: element("words.room.fit")))
        attach("id-room")
        swap.click()
        XCTAssertTrue(element("words.chip.notebook").waitForExistence(timeout: 5))
        XCTAssertTrue(element("words.chip.memories").waitForNonExistence(timeout: 5))
        XCTAssertTrue(waitForText("Swapped “memories” for “notebook”. Nothing is sent yet.", in: element("toast.text")))
    }

    func testConnectingFromTheTabComesBackToIt() {
        app.launch(debugScene: "id-off")
        let connect = app.buttons["words.ideas.connect"]
        XCTAssertTrue(connect.waitForExistence(timeout: 15))
        attach("id-off")
        connect.click()
        for (field, text) in [("clientID", "SEARCHADS.example"), ("teamID", "SEARCHADS.example"), ("keyID", "example-key")] {
            let input = app.textFields["appleAds.\(field)"]
            XCTAssertTrue(input.waitForExistence(timeout: 5))
            input.click()
            input.typeText(text)
        }
        app.buttons["appleAds.connectButton"].click()
        XCTAssertTrue(element("words.idea.notebook").waitForExistence(timeout: 10))
        XCTAssertFalse(connect.exists)
    }

    func testAnotherCategoryShowsItsWords() {
        app.launch(debugScene: "id-none")
        XCTAssertTrue(element("words.ideas.none").waitForExistence(timeout: 15))
        XCTAssertTrue(element("words.category.recipes").waitForExistence(timeout: 5))
        app.buttons["words.changeCategory"].click()
        let travel = element("words.genre.TRAVEL")
        for _ in 0..<5 where !travel.isHittable {
            app.descendants(matching: .any)["words.genre"].firstMatch.scroll(byDeltaX: 0, deltaY: -120)
        }
        travel.click()
        app.buttons["words.genre.show"].click()
        XCTAssertTrue(element("words.category.calendar").waitForExistence(timeout: 5))
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// A row is one element, for VoiceOver; its button is at the end.
    private func clickAction(of row: XCUIElement) {
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).withOffset(CGVector(dx: -24, dy: 0)).click()
    }

    private func waitForText(_ text: String, in element: XCUIElement) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@ OR label == %@", text, text), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
