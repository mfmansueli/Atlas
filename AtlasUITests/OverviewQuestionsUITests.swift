//
//  OverviewQuestionsUITests.swift
//  AtlasUITests
//

import XCTest

/// Apple's questions, one at a time, from the Overview's version card
/// (board 105; `ov-a`, `ov-q`, `ov-q-check`): nothing is chosen for the
/// person, a Yes says what it changes, answers are kept with Finish Later,
/// and Save Answers settles the card.
@MainActor
final class OverviewQuestionsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testTheButtonOpensTheFirstQuestionWithNothingChosen() {
        app.launch(debugScene: "ov-a")
        let answer = app.buttons["overview.version.answer"]
        XCTAssertTrue(answer.waitForExistence(timeout: 15))
        answer.click()
        XCTAssertTrue(element("question.sheet").waitForExistence(timeout: 10))
        XCTAssertTrue(says("question.place", "1 of 4 · Age Rating"))
        XCTAssertFalse(app.buttons["question.choice.affirmative"].isSelected)
        XCTAssertFalse(app.buttons["question.choice.negative"].isSelected)
        XCTAssertFalse(app.buttons["question.continue"].isEnabled, "Continue waits for an answer")
        XCTAssertFalse(app.buttons["question.back"].exists, "Nothing comes before the first")
        attach("ov-q")
    }

    func testAnswersLeadToTheCheckAndBack() {
        app.launch(debugScene: "ov-q")
        XCTAssertTrue(element("question.sheet").waitForExistence(timeout: 15))
        choose("affirmative")
        XCTAssertTrue(says("question.note", "age rating becomes 13+"), "A Yes says what it changes")
        next()
        XCTAssertTrue(says("question.place", "2 of 4"))
        choose("negative")
        next()
        choose("negative")
        next()
        XCTAssertTrue(says("question.place", "4 of 4 · App Compliance"))
        choose("no")
        next()

        XCTAssertTrue(says("question.review.count", "4 of 4 answered"))
        XCTAssertTrue(app.buttons["question.save"].exists)
        attach("ov-q-check")
        element("question.change.ageRating.socialMedia").click()
        XCTAssertTrue(says("question.place", "1 of 4"))
        XCTAssertTrue(app.buttons["question.choice.affirmative"].isSelected, "The answer is still there")
    }

    /// Finish Later closes the sheet; the card counts what's left.
    func testFinishLaterKeepsTheAnswers() {
        app.launch(debugScene: "ov-q")
        XCTAssertTrue(element("question.sheet").waitForExistence(timeout: 15))
        choose("negative")
        next()
        app.buttons["question.later"].click()
        XCTAssertTrue(element("question.sheet").waitForNonExistence(timeout: 10))
        XCTAssertTrue(says("overview.version.title", "Answer 3 more questions to submit 1.4"))
        XCTAssertEqual(app.buttons["overview.version.answer"].label, "Continue…")
        XCTAssertTrue(app.buttons["overview.row.ageRating"].label.contains("1 of 3 questions answered"))
    }

    /// The Yes and the No move with the arrow keys, and Return continues.
    func testTheKeyboardAnswers() {
        app.launch(debugScene: "ov-q")
        XCTAssertTrue(element("question.sheet").waitForExistence(timeout: 15))
        app.typeKey(.downArrow, modifierFlags: [])
        XCTAssertTrue(app.buttons["question.continue"].isEnabled)
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(says("question.place", "2 of 4"))
    }

    /// Saved: the questions leave the card, and what Apple's API can't take
    /// is said to go on Apple's website.
    func testSavingSettlesTheCard() {
        app.launch(debugScene: "ov-q-check")
        XCTAssertTrue(says("question.review.explanation", "App Compliance you enter on Apple’s website", timeout: 15))
        app.buttons["question.save"].click()
        XCTAssertTrue(element("question.sheet").waitForNonExistence(timeout: 15))
        XCTAssertTrue(says("toast.text", "4 answers saved. 1.4 can be submitted."))
        XCTAssertTrue(says("overview.version.title", "Fix 2 things before you submit 1.4"))
        XCTAssertFalse(app.buttons["overview.row.ageRating"].exists)
        XCTAssertTrue(says("overview.version.group.elsewhere", "Enter this on Apple’s website"))
    }

    private func choose(_ choice: String) {
        let row = app.buttons["question.choice.\(choice)"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.click()
    }

    private func next() {
        let button = app.buttons["question.continue"]
        let enabled = NSPredicate(format: "isEnabled == true")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: enabled, object: button)], timeout: 5), .completed)
        button.click()
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func says(_ identifier: String, _ words: String, timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: "value CONTAINS %@ OR label CONTAINS %@", words, words)
        return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element(identifier))], timeout: timeout) == .completed
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
