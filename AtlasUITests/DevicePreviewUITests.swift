//
//  DevicePreviewUITests.swift
//  AtlasUITests
//

import XCTest

/// Preview for an app without an iPhone version (board 116), in DEBUG
/// scenes: nothing reaches Apple.
@MainActor
final class DevicePreviewUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheWatchPageOpensAtRealSizeAndGetsLarger() {
        open("wv-shots")
        XCTAssertFalse(element("screenshots.preview.side").exists, "Nothing waits")
        let larger = element("screenshots.preview.larger")
        XCTAssertTrue(larger.waitForExistence(timeout: 5))
        XCTAssertEqual(larger.label, "Show Larger, one and a half times")
        larger.click()
        expect(larger, "label == 'Show Real Size'")
    }

    func testNowAndAfterThePushSayWhatChanges() {
        open("wv-wait")
        let note = element("screenshots.preview.note")
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        expect(note, "value BEGINSWITH 'Outlined: 2 new screenshots.' OR label BEGINSWITH 'Outlined: 2 new screenshots.'")
        element("screenshots.preview.side.now").click()
        expect(note, "value CONTAINS 'the same size in every language' OR label CONTAINS 'the same size in every language'")
    }

    func testEscClosesIt() {
        open("wv-mac")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(element("screenshots.preview").waitForNonExistence(timeout: 5))
    }

    func testAPageWithoutScreenshotsOpensAddScreenshots() {
        open("wv-none")
        element("screenshots.preview.add").click()
        XCTAssertTrue(element("screenshots.preview").waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.sheets.firstMatch.waitForExistence(timeout: 5), "Add Screenshots opens once Preview is gone")
    }

    private func open(_ scene: String) {
        app.launch(debugScene: scene)
        XCTAssertTrue(element("screenshots.preview").waitForExistence(timeout: 20))
    }

    private func expect(_ target: XCUIElement, _ format: String) {
        expectation(for: NSPredicate(format: format), evaluatedWith: target)
        waitForExpectations(timeout: 5)
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }
}
