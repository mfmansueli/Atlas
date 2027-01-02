//
//  SampleAppUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 114's Sample App in the `sm-` DEBUG scenes: in from Welcome
/// without a key, App Review's two answers, and out again. It's kept in
/// memory, and nothing reaches Apple.
@MainActor
final class SampleAppUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testWithoutAKeyWelcomeOpensTheSample() {
        app.launch(debugScene: "sm-welcome")
        let button = app.buttons["welcome.trySample"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 15))
        button.click()
        XCTAssertTrue(saysSample(timeout: 15))
        // A heading isn't a static text to XCUITest.
        XCTAssertTrue(app.descendants(matching: .any)["workspace.title"].firstMatch.waitForExistence(timeout: 10))
    }

    func testConnectingGoesBackToTheSample() {
        app.launch(debugScene: "sm-connect")
        let back = app.buttons["Back to Sample App"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 15))
        back.click()
        XCTAssertTrue(saysSample(timeout: 10))
    }

    /// Nobody at Apple gets 1.4: each answer shows what comes after it.
    func testBothAnswersToTheVersion() {
        for (answer, next) in [("showApproval", "release"), ("showRejection", "resubmit")] {
            app.launch(debugScene: "sm-wait")
            let button = app.buttons["overview.version.\(answer)"].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 15), answer)
            button.click()
            XCTAssertTrue(app.buttons["overview.version.\(next)"].firstMatch.waitForExistence(timeout: 10), answer)
            app.terminate()
        }
    }

    func testAPagesRejection() {
        app.launch(debugScene: "sm-pp-wait")
        let button = app.buttons["pages.status.showRejection"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 20))
        button.click()
        let rejected = app.staticTexts.matching(identifier: "pages.status.text").matching(NSPredicate(format: "value CONTAINS 'Rejected in the sample.'"))
        XCTAssertTrue(rejected.firstMatch.waitForExistence(timeout: 10))
    }

    func testStartOverHasUndo() {
        app.launch(debugScene: "sm-over")
        XCTAssertTrue(app.staticTexts["Lumen Journal is back to how it started."].firstMatch.waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Undo"].firstMatch.exists)
    }

    /// The sidebar's app card is one button, and says it's the sample: the
    /// mark drawn on it isn't an element of its own.
    private func saysSample(timeout: TimeInterval) -> Bool {
        app.buttons.matching(identifier: "sidebar.appSwitcher").matching(NSPredicate(format: "label BEGINSWITH 'Sample app:'")).firstMatch
            .waitForExistence(timeout: timeout)
    }
}
