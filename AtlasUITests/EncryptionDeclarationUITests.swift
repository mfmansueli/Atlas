//
//  EncryptionDeclarationUITests.swift
//  AtlasUITests
//

import XCTest

/// Export Compliance's encryption declaration, in the `info-declaration*`
/// DEBUG scenes (sample data, simulated App Store Connect; nothing leaves
/// the Mac). The open panel isn't driven: Choose File… is only checked to
/// be there.
@MainActor
final class EncryptionDeclarationUITests: XCTestCase {
    private var app: XCUIApplication!
    private let declaration = "appInformation.export.declaration"

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheDocumentIsTakenBack() {
        app.launch(debugScene: "info-declaration")
        let remove = app.buttons["\(declaration).document.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: 15))
        XCTAssertTrue(element("\(declaration).description").exists)
        reveal(remove)
        remove.click()
        XCTAssertTrue(app.buttons["\(declaration).document.choose"].waitForExistence(timeout: 5))
    }

    func testADocumentAppleCouldntReadIsReplacedThere() {
        app.launch(debugScene: "info-declaration-failed")
        XCTAssertTrue(element("\(declaration).state").waitForExistence(timeout: 15))
        XCTAssertTrue(element("\(declaration).document.open").exists)
        XCTAssertFalse(app.buttons["\(declaration).document.choose"].exists)
        XCTAssertFalse(element("\(declaration).description").exists)
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// The page scrolls until `target` is in view.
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
