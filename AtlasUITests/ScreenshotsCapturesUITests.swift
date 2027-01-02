//
//  ScreenshotsCapturesUITests.swift
//  AtlasUITests
//

import XCTest

/// Boards 115 and 117 on screen: the set's line of an app without an iPhone
/// or iPad version, and importing captures for Apple Watch and Apple Vision
/// Pro, on DEBUG scenes.
@MainActor
final class ScreenshotsCapturesUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testAMacAppHasTheSetsLineInsteadOfTabsAndDevices() {
        app.launch(debugScene: "ho-mac")
        let line = element("screenshots.page.spec.summary")
        XCTAssertTrue(line.waitForExistence(timeout: 20))
        XCTAssertEqual(text(of: line), "Mac set, 5 of 10 screenshots, 2880 by 1800 pixels, required")
        XCTAssertFalse(element("screenshots.page.kind").exists)
        XCTAssertFalse(element("screenshots.page.device").exists)
        XCTAssertTrue(element("screenshots.page.make").exists)
        attachScreenshot("Mac only")
    }

    func testTwoWatchSizesAskForOneThenAddItsFiles() {
        app.launch(debugScene: "ic-mix")
        let title = element("captures.device.sheet.title")
        XCTAssertTrue(title.waitForExistence(timeout: 20))
        XCTAssertEqual(text(of: title), "Choose one size")
        element("captures.device.sheet.ok").click()
        wait(for: title, toSay: "Import 5 captures")
        attachScreenshot("Import, Apple Watch")
        element("captures.device.sheet.ok").click()
        let line = element("screenshots.page.spec.summary")
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        XCTAssertTrue(text(of: line).hasPrefix("Apple Watch set, 5 of 10 screenshots"), text(of: line))
        attachScreenshot("Added, Apple Watch")
    }

    func testTheVisionProCapturesThatFitGoOnToWhatAtlasMade() {
        app.launch(debugScene: "ic-vbad")
        let title = element("captures.device.sheet.title")
        XCTAssertTrue(title.waitForExistence(timeout: 20))
        XCTAssertEqual(text(of: title), "Import 2 of 4 captures")
        attachScreenshot("Two have the wrong size")
        element("captures.device.sheet.ok").click()
        let results = element("captures.device.results.title")
        XCTAssertTrue(results.waitForExistence(timeout: 10))
        XCTAssertEqual(text(of: results), "Atlas made 2 screenshots")

        element("captures.device.caption.night-lake.png").click()
        let field = element("captures.device.caption.field")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.click()
        field.typeText("Sleep by the lake")
        element("captures.device.caption.done").click()
        attachScreenshot("What Atlas made")
        element("captures.device.results.use").click()
        XCTAssertTrue(element("screenshots.page.spec.summary").waitForExistence(timeout: 10))
    }

    // MARK: - Helpers

    private func wait(for element: XCUIElement, toSay words: String) {
        let said = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@ OR label == %@", words, words), object: element
        )
        XCTAssertEqual(XCTWaiter().wait(for: [said], timeout: 5), .completed, text(of: element))
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func text(of element: XCUIElement) -> String {
        (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }
}
