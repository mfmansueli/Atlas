//
//  FirstRunLoopUITests.swift
//  AtlasUITests
//

import XCTest

/// Board 102, first run to the first worthwhile change: the key found in
/// Downloads (Use It, then only the Issuer ID; nothing found; Apple
/// refusing the role) and, in Free, which app is Free's.
@MainActor
final class FirstRunLoopUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    // MARK: - The key in Downloads

    /// `h`: the found file with Use It and Choose Another…; Connect waits
    /// for the Issuer ID. Use It turns the card green with Change.
    func testUseItTakesTheFoundKeyAndLeavesOnlyTheIssuerID() {
        app.launch(debugScene: "h")
        let card = element("foundFile.card")
        XCTAssertTrue(card.waitForExistence(timeout: 15), "The found-key card shows")
        XCTAssertTrue(waitForText("Found AuthKey_2X9R4HXF34.p8 in Downloads", in: element("foundFile.title")))
        XCTAssertTrue(waitForText("Key ID 2X9R4HXF34 · downloaded today at", in: element("foundFile.hint")))
        XCTAssertTrue(button("connect.found.chooseAnother").exists)
        XCTAssertFalse(element("connect.keyIDField").exists, "The file's name gives the Key ID")
        XCTAssertFalse(button("connect.connectButton").isEnabled, "Connect waits for the Issuer ID")
        attach("h")

        button("connect.found.useIt").click()
        XCTAssertTrue(waitForText("Copied into Atlas’s keychain. You can delete the download.", in: element("foundFile.hint")))
        XCTAssertTrue(waitForText("AuthKey_2X9R4HXF34.p8 · Key ID 2X9R4HXF34", in: element("foundFile.title")))
        XCTAssertTrue(button("connect.found.change").exists)
        XCTAssertFalse(button("connect.connectButton").isEnabled)

        let issuer = element("connect.issuerIDField")
        issuer.click()
        issuer.typeText("69a6de7f-3c2e-47e3-e053-5b8c7c11a4d1")
        XCTAssertTrue(button("connect.connectButton").isEnabled, "The key and the Issuer ID are all Connect needs")
        attach("h-use")
    }

    /// `h-use`: Use It clicked and the Issuer ID in; Change goes back to
    /// the offer.
    func testChangeOffersTheFoundKeyAgain() {
        app.launch(debugScene: "h-use")
        let change = button("connect.found.change")
        XCTAssertTrue(change.waitForExistence(timeout: 15))
        XCTAssertTrue(button("connect.connectButton").isEnabled)
        change.click()
        XCTAssertTrue(button("connect.found.useIt").waitForExistence(timeout: 5))
        XCTAssertFalse(button("connect.connectButton").isEnabled)
    }

    /// `h-check`: grey, no AI, while Apple answers.
    func testTheCheckSaysWhatItReads() {
        app.launch(debugScene: "h-check")
        XCTAssertTrue(element("foundFile.card").waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("Checking the key with Apple…", in: element("foundFile.title"), timeout: 10))
        XCTAssertTrue(waitForText("Reading which apps it can see", in: element("foundFile.hint")))
        XCTAssertFalse(button("connect.connectButton").isEnabled)
        attach("h-check")
    }

    /// `h-err`: Apple refused the role: the amber banner, Choose Another…,
    /// and the code only under Show Details.
    func testARefusedRoleSaysWhichKeyToMake() {
        app.launch(debugScene: "h-err")
        let banner = element("connect.error")
        XCTAssertTrue(banner.waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("From Downloads", in: element("foundFile.hint")))
        XCTAssertTrue(button("connect.found.chooseAnother").exists)
        XCTAssertFalse(element("connect.error.details").exists, "Apple's answer waits under Show Details")
        button("connect.error.showDetails").click()
        XCTAssertTrue(waitForText("403 (FORBIDDEN_ERROR)", in: element("connect.error.details")))
        attach("h-err")
    }

    /// `h-none`: where to make a key, Choose File…, and both fields.
    func testNoKeyFileSaysWhereToMakeOne() {
        app.launch(debugScene: "h-none")
        XCTAssertTrue(element("foundFile.card").waitForExistence(timeout: 15))
        XCTAssertTrue(waitForText("No key file in Downloads", in: element("foundFile.title")))
        XCTAssertTrue(button("connect.openAppStoreConnect").exists)
        XCTAssertTrue(button("connect.found.chooseFile").exists)
        XCTAssertTrue(element("connect.issuerIDField").exists)
        XCTAssertTrue(element("connect.keyIDField").exists)
        attach("h-none")
    }

    // MARK: - Which app is Free's

    /// `h-app`: the apps, one picked; Manage <app> opens it in the library.
    func testFreeAsksWhichAppAndManageOpensIt() {
        app.launch(debugScene: "h-app")
        let list = element("freeApp.list")
        XCTAssertTrue(list.waitForExistence(timeout: 15), "Free asks which app before opening one")
        XCTAssertTrue(waitForText("Which app is yours to manage on Free?", in: element("freeApp.title")))
        XCTAssertTrue(waitForText("You can switch apps once a month in Settings.", in: element("freeApp.hint")))
        let selected = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND isSelected == true", "freeApp.row.")).firstMatch
        XCTAssertTrue(selected.waitForExistence(timeout: 5), "One app is picked as the screen opens")
        let manage = button("freeApp.manage")
        XCTAssertTrue(manage.label.hasPrefix("Manage "), manage.label)
        XCTAssertTrue(button("freeApp.tryPro").exists)
        attach("h-app")

        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "freeApp.row."))
        XCTAssertGreaterThan(rows.count, 1)
        let other = rows.element(boundBy: rows.count - 1)
        let name = other.label.components(separatedBy: ".").first ?? ""
        other.click()
        XCTAssertEqual(manage.label, "Manage \(name)")
        manage.click()
        XCTAssertTrue(element("workspace.overview").waitForExistence(timeout: 15), "The picked app opens")
        XCTAssertFalse(list.exists)
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// Any kind of button: one that looks like a link is a link to XCUITest.
    private func button(_ identifier: String) -> XCUIElement {
        element(identifier)
    }

    private func waitForText(_ text: String, in element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)
        return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout) == .completed
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
