//
//  PageTestUITests.swift
//  AtlasUITests
//

import XCTest

/// The page test in Screenshots (README-DS §38, board 122), through the
/// DEBUG scenes `te-…`: preparing one, an icon the app doesn't have, a
/// running test, Use Version B…, what's left after it, and loading, an
/// error and a test made outside Atlas. App Store Connect is made up, so
/// nothing leaves the Mac.
@MainActor
final class PageTestUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    // MARK: - Preparing one

    func testThePageIsReadyToSubmit() {
        open("te-set")
        XCTAssertTrue(text(of: element("pageTest.title")).contains("New page test"))
        XCTAssertTrue(element("pageTest.card.page").exists)
        XCTAssertTrue(app.buttons["pageTest.edit.A"].exists)
        XCTAssertTrue(element("pageTest.remove.B").exists, "a Plain button is a link to XCUITest")
        XCTAssertTrue(app.buttons["pageTest.addVersion"].isEnabled)
        XCTAssertTrue(text(of: element("pageTest.footer")).contains("Apple reviews the versions first."))
        XCTAssertTrue(app.buttons["pageTest.submit"].isEnabled)
        attach("Page test ready")
    }

    /// Submitting asks first: what, who, when and how to undo.
    func testSubmitAsksFirst() {
        open("te-set")
        app.buttons["pageTest.submit"].click()
        XCTAssertTrue(element("pageTest.submitSheet").waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["pageTest.submit.confirm"].isEnabled)
        app.buttons["pageTest.submit.cancel"].click()
        XCTAssertTrue(element("pageTest.submitSheet").waitForNonExistence(timeout: 10))
    }

    func testAnIconTheAppDoesntHaveStopsTheTest() {
        open("te-icon")
        XCTAssertFalse(app.buttons["pageTest.submit"].isEnabled)
        XCTAssertTrue(text(of: element("pageTest.footer")).contains("Version B can’t start with an icon that isn’t in the app."))
        XCTAssertTrue(hasLabel("Version B can’t start. This icon isn’t in build 204, the one on the App Store."))
        attach("Icon not in the app")

        // The icon was all Version B had: without it, B has nothing to test.
        app.buttons["pageTest.icon.keep"].click()
        XCTAssertTrue(app.buttons["pageTest.icon.keep"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(text(of: element("pageTest.footer")).contains("Version B needs something new."))
        element("pageTest.remove.B").click()
        let ready = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: app.buttons["pageTest.submit"])
        wait(for: [ready], timeout: 10)
    }

    // MARK: - Running

    func testARunningTestHasNoResultAndOffersEachVersion() {
        open("te-run")
        XCTAssertTrue(text(of: element("pageTest.title")).contains("Warm colors"))
        XCTAssertTrue(text(of: element("pageTest.day")).contains("Day 12"))
        XCTAssertTrue(hasLabel("Version B, 25 percent of people, new screenshots and icon"))
        XCTAssertTrue(app.buttons["pageTest.results"].exists)
        XCTAssertTrue(app.buttons["pageTest.use.sample-version-a"].exists)
        XCTAssertTrue(app.buttons["pageTest.use.sample-version-b"].exists)
        attach("Running")
    }

    func testStoppingAsksThenLeavesThePageFree() {
        open("te-run")
        app.buttons["pageTest.stop"].click()
        XCTAssertTrue(element("pageTest.confirm").waitForExistence(timeout: 10))
        app.buttons["pageTest.confirm.action"].click()
        XCTAssertTrue(app.buttons["pageTest.addVersion"].waitForExistence(timeout: 15))
    }

    func testBackGoesToTheScreenshots() {
        open("te-run")
        app.buttons["pageTest.back"].click()
        XCTAssertTrue(element("pageTest.page").waitForNonExistence(timeout: 10))
    }

    // MARK: - Using a version

    func testUsingAVersionSaysWhatChangesAndEndsTheTest() {
        open("te-apply")
        XCTAssertTrue(element("pageTest.useSheet").waitForExistence(timeout: 15))
        XCTAssertTrue(text(of: element("pageTest.useSheet.title")).contains("Use Version B on your page?"))
        let next = element("pageTest.useSheet.next")
        XCTAssertEqual(next.value.map { "\($0)" }, "1", "The version being prepared comes checked")
        attach("Use Version B")
        app.buttons["pageTest.useSheet.confirm"].click()
        XCTAssertTrue(app.buttons["pageTest.changeApp"].waitForExistence(timeout: 20), "The icon is left")
    }

    /// The page took it, the version being prepared didn't: said as it is,
    /// with Try Again for that one.
    func testAMissedVersionCanBeTriedAgain() {
        open("te-missed")
        XCTAssertTrue(app.buttons["pageTest.useSheet.confirm"].waitForExistence(timeout: 15))
        app.buttons["pageTest.useSheet.confirm"].click()
        let missed = element("pageTest.useSheet.missed")
        XCTAssertTrue(missed.waitForExistence(timeout: 20))
        attach("Version in preparation missed")
        app.buttons["pageTest.useSheet.tryAgain"].click()
        XCTAssertTrue(app.buttons["pageTest.changeApp"].waitForExistence(timeout: 20))
    }

    func testAUsedVersionLeavesTheIconAndANewTest() {
        open("te-done")
        XCTAssertTrue(text(of: element("pageTest.subtitle")).contains("You chose Version B. Its screenshots are on your page."))
        XCTAssertTrue(app.buttons["pageTest.changeApp"].exists)
        attach("Version B used")
        app.buttons["pageTest.new"].click()
        XCTAssertTrue(app.buttons["pageTest.addVersion"].waitForExistence(timeout: 10))
    }

    // MARK: - Other states

    func testLoadingAndAnError() {
        app.launch(debugScene: "te-load")
        XCTAssertTrue(element("pageTest.loading").waitForExistence(timeout: 30))
        app.terminate()
        app.launch(debugScene: "te-err")
        XCTAssertTrue(element("pageTest.loadError").waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["pageTest.loadError.tryAgain"].exists)
        attach("Apple didn't answer")
    }

    func testATestMadeOutsideAtlasShowsAsItIs() {
        open("te-outside")
        XCTAssertTrue(text(of: element("pageTest.title")).contains("Search image, November"))
        XCTAssertTrue(hasLabel("Outcome, 40 percent of people, new header or search image"))
        XCTAssertTrue(app.buttons["pageTest.stop"].exists)
        attach("Made outside Atlas")
    }

    func testAnAssistantsSuggestionStillAsks() {
        open("te-suggest")
        XCTAssertTrue(element("pageTest.suggestion").waitForExistence(timeout: 10))
        app.buttons["pageTest.suggestion.use"].click()
        XCTAssertTrue(element("pageTest.useSheet").waitForExistence(timeout: 10))
        attach("Suggested version")
    }

    // MARK: - Helpers

    private func open(_ scene: String) {
        app.launch(debugScene: scene)
        XCTAssertTrue(element("pageTest.cards").waitForExistence(timeout: 30))
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func hasLabel(_ label: String) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch.exists
    }

    /// The label and the value, whichever it has (a text's is its value).
    private func text(of element: XCUIElement) -> String {
        [element.label, element.value as? String ?? ""].filter { !$0.isEmpty }.joined(separator: " ")
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
