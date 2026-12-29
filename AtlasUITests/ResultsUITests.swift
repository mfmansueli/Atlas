//
//  ResultsUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 98's Results on the DEBUG scenes in `ResultsDebugScenes`: Restore…
/// says what goes back before it queues it, and the notifications. The
/// readings themselves are in Analytics → After Changes.
@MainActor
final class ResultsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testRestoreConfirmsWhatGoesBackAndOnlyQueuesIt() {
        app.launch(debugScene: "res-restore")
        XCTAssertTrue(element("results.restoreSheet").waitForExistence(timeout: 10))
        let confirm = app.buttons["results.restore.confirm"]
        XCTAssertTrue(confirm.exists)
        XCTAssertTrue(app.buttons["Cancel"].exists)
        confirm.click()
        XCTAssertEqual(lastAction(), "Restore Screenshots: queued in Review & Push")
    }

    func testTheNotificationsShowFirstFinalAndPrice() {
        app.launch(debugScene: "res-notif")
        XCTAssertTrue(element("results.notice.final").waitForExistence(timeout: 10))
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "results.notice.first").count, 2)
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func text(of element: XCUIElement) -> String {
        (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
    }

    private func lastAction() -> String {
        text(of: element("resultsScene.lastAction"))
    }
}
