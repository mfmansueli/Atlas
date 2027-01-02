//
//  LicenseAgreementUITests.swift
//  AtlasUITests
//

import XCTest

/// General's license agreement and streamlined purchasing, in the
/// `info-license*` DEBUG scenes (sample data, simulated App Store Connect;
/// nothing leaves the Mac).
@MainActor
final class LicenseAgreementUITests: XCTestCase {
    private var app: XCUIApplication!
    private let license = "appInformation.general.license"

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testAnAssistantsAgreementIsAccepted() {
        app.launch(debugScene: "info-license-suggested")
        let accept = app.buttons["\(license).accept"]
        XCTAssertTrue(accept.waitForExistence(timeout: 15))
        XCTAssertTrue(element("\(license).text").exists)
        reveal(accept)
        accept.click()
        XCTAssertTrue(element("\(license).pending").waitForExistence(timeout: 5))
        XCTAssertFalse(accept.exists)
        app.buttons["\(license).undo"].click()
        XCTAssertTrue(element("\(license).text").waitForNonExistence(timeout: 5))
    }

    func testTheCountriesAreChosenInASheet() {
        app.launch(debugScene: "info-license")
        let choose = app.buttons["\(license).countries"]
        XCTAssertTrue(choose.waitForExistence(timeout: 15))
        reveal(choose)
        choose.click()
        let sheet = "\(license).countriesSheet"
        let everywhere = element("\(sheet).everywhere")
        XCTAssertTrue(everywhere.waitForExistence(timeout: 5))
        everywhere.click()
        app.buttons["\(sheet).done"].click()
        XCTAssertTrue(element("\(license).pending").waitForExistence(timeout: 5))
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
