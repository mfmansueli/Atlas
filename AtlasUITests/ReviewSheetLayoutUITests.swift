//
//  ReviewSheetLayoutUITests.swift
//  AtlasUITests
//

import XCTest

/// Review & Push is never taller than the window. It used to be 660 pt (690
/// with images) whatever the window's height, so at 860 × 560 its buttons
/// were below the window; and longer words made it wider than itself, which
/// cut the title and the buttons.
@MainActor
final class ReviewSheetLayoutUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// Every state: one change, six, a note with a blocked change, images,
    /// a push that ended well or partly, and Activity.
    func testEveryStateFitsTheSmallestWindow() {
        continueAfterFailure = true
        for (scene, top, button) in Self.states {
            launch(scene, size: "860x560")
            XCTAssertTrue(element(button).waitForExistence(timeout: 20), scene)
            assertItFits(scene, parts: [top, button])
            attach(scene)
            app.terminate()
        }
    }

    /// Twice as long, the words wrap or become a menu: nothing is cut.
    func testDoubledWordsStayInside() {
        continueAfterFailure = true
        for (scene, top, button) in Self.states {
            launch(scene, size: "860x560", extra: ["-NSDoubleLocalizedStrings", "YES"])
            XCTAssertTrue(element(button).waitForExistence(timeout: 20), scene)
            assertItFits("\(scene), doubled", parts: [top, button])
            attach("\(scene) doubled")
            app.terminate()
        }
    }

    func testTheListScrollsBetweenTheTitleAndTheButtons() {
        launch("review", size: "860x560")
        let push = element("review.pushAll")
        XCTAssertTrue(push.waitForExistence(timeout: 20))
        let resting = push.frame
        let first = element("review.row.price.6450100002.CAN")
        XCTAssertTrue(first.isHittable)
        element("review.sheet").scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -1200)
        XCTAssertFalse(first.exists && first.isHittable, "The list didn't scroll")
        XCTAssertEqual(push.frame, resting)
        XCTAssertTrue(push.isHittable)
    }

    func testATallWindowKeepsItsOwnHeight() {
        launch("review", size: "1200x860")
        let sheet = element("review.sheet")
        XCTAssertTrue(sheet.waitForExistence(timeout: 20))
        XCTAssertEqual(sheet.frame.height, 660, accuracy: 1)
    }

    // MARK: - Helpers

    /// A scene, what's at the sheet's top and its last button.
    private static let states = [
        ("tg-rp", "review.tabs", "review.pushAll"),
        ("review-six", "review.tabs", "review.pushAll"),
        ("push-conflict", "review.tabs", "review.pushAll"),
        ("shots-review", "review.tabs", "review.pushAll"),
        ("push-done", "push.title", "push.done"),
        ("push-partial", "push.title", "push.done"),
        ("activity", "review.tabs", "activity.done"),
    ]

    private func launch(_ scene: String, size: String, extra: [String] = []) {
        app.launchArguments = ["-AtlasDebugScene", scene, "-AtlasDebugWindowSize", size, "-ApplePersistenceIgnoreState", "YES"] + extra
        app.launch()
    }

    private func assertItFits(_ name: String, parts: [String], file: StaticString = #filePath, line: UInt = #line) {
        let window = app.windows.firstMatch.frame.insetBy(dx: -1, dy: -1)
        let sheet = element("review.sheet").frame
        XCTAssertTrue(window.contains(sheet), "\(name): the sheet at \(sheet) leaves the window at \(window)", file: file, line: line)
        for part in parts {
            let frame = element(part).frame
            XCTAssertTrue(sheet.contains(frame), "\(name): \(part) at \(frame) leaves the sheet at \(sheet)", file: file, line: line)
        }
    }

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
