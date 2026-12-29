//
//  OverviewQuestionsModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: the questions sheet asks one at a time, keeps what was
/// answered, and saves only once every answer was checked.
@MainActor
@Suite("Overview · questions sheet")
struct OverviewQuestionsModelTests {
    private typealias Support = OverviewTestSupport

    private let drafts = OverviewQuestionDraftStore(defaults: nil)
    private let sent = Sent()

    /// What the sheet sent, and whether Apple refuses it.
    private final class Sent {
        var answers: [[String: String]] = []
        var refuses = false
    }

    private func model() -> OverviewQuestionsModel {
        let sent = sent
        return OverviewQuestionsModel(appID: Support.appID, questions: Support.questions, drafts: drafts) { answers in
            if sent.refuses { throw AppStoreConnectError.server(statusCode: 500, detail: nil) }
            sent.answers.append(Dictionary(uniqueKeysWithValues: answers.map { ($0.key.id, $0.value) }))
        }
    }

    private func answerAll(_ model: OverviewQuestionsModel) {
        while let question = model.question {
            model.choose(question.choices[1].id)
            model.next()
        }
    }

    @Test func nothingIsChosenForThePerson() {
        let model = model()
        #expect(model.index == 0)
        #expect(model.choice == nil)
        #expect(!model.canContinue)
        #expect(!model.canGoBack)
        model.next()
        #expect(model.index == 0, "Continue waits for an answer")
    }

    @Test func continueGoesToTheNextOpenQuestionThenTheCheck() {
        let model = model()
        model.choose("negative")
        model.next()
        #expect(model.index == 1)
        #expect(model.canGoBack)
        model.back()
        #expect(model.index == 0)
        #expect(model.choice?.id == "negative")
        answerAll(model)
        #expect(model.page == .review)
        #expect(model.isComplete)
    }

    @Test func finishLaterKeepsTheAnswersAndOpensOnTheNextOne() {
        let first = model()
        first.choose("negative")
        first.next()
        first.choose("affirmative")
        let again = model()
        #expect(again.index == 2, "two answers are kept")
        #expect(again.answers.count == 2)
    }

    @Test func changingAnAnswerGoesBackToTheCheck() {
        let model = model()
        answerAll(model)
        model.change(Support.questions[1])
        #expect(model.index == 1)
        model.choose("affirmative")
        model.next()
        #expect(model.page == .review)
        model.change(Support.questions[0])
        model.back()
        #expect(model.page == .review)
        model.back()
        #expect(model.index == 3)
    }

    @Test func theArrowKeysMoveThroughTheAnswers() {
        let model = model()
        model.moveChoice(by: 1)
        #expect(model.choice?.id == "affirmative", "the first one, when none is chosen")
        model.moveChoice(by: 1)
        #expect(model.choice?.id == "negative")
        model.moveChoice(by: 1)
        #expect(model.choice?.id == "negative")
        model.moveChoice(by: -1)
        #expect(model.choice?.id == "affirmative")
    }

    @Test func savingSendsEveryAnswerOnceAndForgetsTheDrafts() async {
        let model = model()
        #expect(await !model.save(), "nothing goes before every answer is given")
        answerAll(model)
        #expect(await model.save())
        #expect(sent.answers.count == 1)
        #expect(sent.answers.first?.count == 4)
        #expect(sent.answers.first?["compliance.traderStatus"] == OverviewQuestion.noID)
        #expect(drafts.answers(for: Support.appID).isEmpty)
    }

    @Test func aRefusedSaveKeepsTheAnswersAndSaysWhy() async {
        sent.refuses = true
        let model = model()
        answerAll(model)
        #expect(await !model.save())
        #expect(model.error != nil)
        #expect(!model.isSaving)
        #expect(drafts.answers(for: Support.appID).count == 4)
        sent.refuses = false
        #expect(await model.save())
        #expect(model.error == nil)
    }

    @Test func draftsOfQuestionsAppleStoppedAskingDontCount() {
        drafts.set(["ageRating.socialMedia": "negative", "ageRating.gone": "affirmative", "compliance.traderStatus": "maybe"], for: Support.appID)
        #expect(drafts.answers(for: Support.appID, to: Support.questions) == ["ageRating.socialMedia": "negative"])
    }

    @Test func draftsOutliveTheApp() throws {
        let name = "OverviewQuestionDrafts.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        OverviewQuestionDraftStore(defaults: defaults).set(["ageRating.socialMedia": "negative"], for: "app")
        #expect(OverviewQuestionDraftStore(defaults: defaults).answers(for: "app") == ["ageRating.socialMedia": "negative"])
    }
}
