//
//  LandscapeTemplatesUITests.swift
//  Atlas
//

import XCTest

/// Board 119 through the DEBUG scenes in `LandscapeDebugScenes` (a Mac app
/// with example data; nothing leaves the Mac): using a template keeps the
/// gallery open, and Make Screenshots goes from What to Make to Look, where
/// one of all the templates can be chosen.
@MainActor
final class LandscapeTemplatesUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testUsingATemplateKeepsTheGalleryOpen() {
        app.launch(debugScene: "gl-mac")
        XCTAssertTrue(element("screenshots.templateGallery").waitForExistence(timeout: 20))
        XCTAssertTrue(element("screenshots.gallery.card.above").exists)
        XCTAssertFalse(element("screenshots.gallery.card.proof").exists, "Social Proof doesn't work on a Mac screen")
        let bold = app.buttons["screenshots.starter.boldStack"]
        XCTAssertTrue(bold.waitForExistence(timeout: 5))
        bold.click()
        // "Use This Template" becomes "Start Over from This".
        let isInUse = NSPredicate(format: "label BEGINSWITH %@", "Start Over from This")
        wait(for: [expectation(for: isInUse, evaluatedWith: bold)], timeout: 10)
        XCTAssertTrue(element("screenshots.templateGallery").exists)
        app.buttons["screenshots.gallery.done"].click()
        XCTAssertTrue(element("screenshots.templateGallery").waitForNonExistence(timeout: 5))
    }

    func testMakeScreenshotsGoesFromWhatToMakeToLook() {
        app.launch(debugScene: "wm-one")
        XCTAssertTrue(element("autopilot.landscape.count").waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["autopilot.guided.back"].exists)
        app.buttons["autopilot.guided.next"].click()
        XCTAssertTrue(element("autopilot.guided.plan.stops").waitForExistence(timeout: 5))
        app.buttons["autopilot.guided.next"].click()
        let cinema = element("autopilot.landscape.look.cinema")
        XCTAssertTrue(cinema.waitForExistence(timeout: 5))
        cinema.click()
        XCTAssertTrue(app.buttons["autopilot.guided.start"].exists)

        element("autopilot.landscape.allTemplates").click()
        XCTAssertTrue(element("screenshots.templateGallery").waitForExistence(timeout: 5))
        app.buttons["screenshots.starter.boldStack"].click()
        app.buttons["screenshots.gallery.done"].click()
        XCTAssertTrue(element("autopilot.landscape.look.boldStack").waitForExistence(timeout: 5))
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }
}
