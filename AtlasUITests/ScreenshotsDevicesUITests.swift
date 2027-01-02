//
//  ScreenshotsDevicesUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 94's devices on the Screenshots page (`Shots94DeviceDebugScenes`):
/// the device's line and Sizes, the banner of a device without
/// screenshots, and files of a wrong size refused, saying the sizes the
/// device takes.
@MainActor
final class ScreenshotsDevicesUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheDeviceLineSaysSizeCountAndRequirement() {
        app.launch(debugScene: "sh94-dev-menu")
        let line = element("screenshots.page.spec.summary")
        XCTAssertTrue(line.waitForExistence(timeout: 20))
        XCTAssertTrue(text(of: line).hasPrefix("iPhone 6.9″, 1320 × 2868 pixels"), text(of: line))
        XCTAssertTrue(text(of: line).hasSuffix("Required"), text(of: line))
        XCTAssertTrue(element("screenshots.page.device").exists)
        XCTAssertTrue(element("screenshots.hand.addTile").exists, "The empty slot ends the set")
        attachScreenshot("iPhone 6.9″")
    }

    func testSizesListsTheAcceptedSizes() {
        app.launch(debugScene: "sh94-dev-sizes")
        let sizes = element("screenshots.page.sizes")
        XCTAssertTrue(sizes.waitForExistence(timeout: 20))
        attachScreenshot("Sizes · iPhone")
    }

    func testVisionProWithoutScreenshotsWarns() {
        app.launch(debugScene: "sh94-dev-vision")
        let banner = element("screenshots.devices.empty")
        XCTAssertTrue(banner.waitForExistence(timeout: 20))
        XCTAssertTrue(element("screenshots.devices.empty.add").exists)
        XCTAssertTrue(element("screenshots.makeScreenshots").exists)
        attachScreenshot("Vision Pro, empty")
    }

    func testAWrongSizeIsRefusedWithTheSizesTheDeviceTakes() {
        app.launch(debugScene: "sh94-dev-wrong-size")
        XCTAssertTrue(element("screenshots.hand.addSheet").waitForExistence(timeout: 20))
        let refused = file(saying: "1179 × 2556")
        XCTAssertTrue(refused.waitForExistence(timeout: 5))
        XCTAssertTrue(text(of: refused).contains("1320 × 2868"), text(of: refused))
        XCTAssertEqual(text(of: element("screenshots.hand.sheet.ok")), "Add 1")
        attachScreenshot("Wrong size refused")
    }

    func testAWatchFileOfAnotherSizeIsRefused() {
        app.launch(debugScene: "sh94-dev-watch-mismatch")
        XCTAssertTrue(element("screenshots.hand.addSheet").waitForExistence(timeout: 20))
        XCTAssertTrue(file(saying: "The other languages use 422 × 514.").waitForExistence(timeout: 5))
        XCTAssertFalse(element("screenshots.hand.sheet.ok").isEnabled)
        attachScreenshot("Watch size mismatch")
    }

    /// An app only for Mac opens on Mac, and its menu has no iPhone.
    func testAMacOnlyAppOpensOnMac() {
        app.launch(debugScene: "shots-mac-only-empty")
        let line = element("screenshots.page.spec.summary")
        XCTAssertTrue(line.waitForExistence(timeout: 20))
        XCTAssertTrue(text(of: line).hasPrefix("Mac"), text(of: line))
        XCTAssertTrue(element("screenshots.devices.empty").exists)
        attachScreenshot("Mac only, empty")
    }

    // MARK: - Helpers

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The chosen file whose row says `words`: each row reads as one.
    private func file(saying words: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "screenshots.hand.add.file")
            .matching(NSPredicate(format: "value CONTAINS %@ OR label CONTAINS %@", words, words)).firstMatch
    }

    private func text(of element: XCUIElement) -> String {
        (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }
}
