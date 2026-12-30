//
//  ReviewerFilesUITests.swift
//  AtlasUITests
//

import XCTest

/// App Review's files for the reviewer, in the `info-files*` DEBUG scenes
/// (sample data, simulated App Store Connect; nothing leaves the Mac). The
/// open panel isn't driven: Add Files… is only checked to be there.
@MainActor
final class ReviewerFilesUITests: XCTestCase {
    private var app: XCUIApplication!
    private let files = "appInformation.review.files"

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testEachFileSaysWhereItIs() {
        app.launch(debugScene: "info-files")
        XCTAssertTrue(element(files).waitForExistence(timeout: 15))
        XCTAssertTrue(label(of: "Music license 2026.pdf").contains("In App Store Connect"))
        XCTAssertTrue(label(of: "Weekly reflections demo.mp4").contains("Apple is processing it"))
        XCTAssertTrue(label(of: "Demo 1.3.mp4").contains("Removed when you push"))
        XCTAssertTrue(label(of: "Lumen 1.4 demo.mp4").contains("Not pushed"))
        XCTAssertTrue(element("\(files).problem").exists)
        XCTAssertTrue(app.buttons["\(files).add"].isEnabled)
    }

    func testRemovingAFileCanBeTakenBack() {
        app.launch(debugScene: "info-files")
        let remove = app.buttons["\(files).Music license 2026.pdf.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: 15))
        reveal(remove)
        remove.click()
        let keep = app.buttons["\(files).Music license 2026.pdf.keep"]
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        XCTAssertTrue(label(of: "Music license 2026.pdf").contains("Removed when you push"))
        keep.click()
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        XCTAssertTrue(label(of: "Music license 2026.pdf").contains("In App Store Connect"))
    }

    func testRemovingAWaitingFileTakesItsRowAway() {
        app.launch(debugScene: "info-files")
        let remove = app.buttons["\(files).Lumen 1.4 demo.mp4.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: 15))
        reveal(remove)
        remove.click()
        XCTAssertTrue(element("\(files).Lumen 1.4 demo.mp4").waitForNonExistence(timeout: 5))
    }

    func testTheContactComesFirst() {
        app.launch(debugScene: "info-files-contact")
        let add = app.buttons["\(files).add"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        XCTAssertFalse(add.isEnabled)
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func label(of file: String) -> String {
        element("\(files).\(file).name").label
    }

    /// The section is under the notes: the page scrolls until `target` is in
    /// view.
    private func reveal(_ target: XCUIElement) {
        let page = element("appInformation.pageContent")
        guard page.exists else { return }
        var tries = 0
        while tries < 12 {
            if target.frame.minY >= page.frame.minY, target.frame.maxY <= page.frame.maxY - 8 { return }
            page.scroll(byDeltaX: 0, deltaY: target.frame.minY < page.frame.minY ? 200 : -200)
            tries += 1
        }
    }
}
