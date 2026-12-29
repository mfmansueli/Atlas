//
//  OverviewQuestionBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: Apple's questions in plain words, with what each answer
/// changes and nothing chosen for the person.
@Suite("Overview · Apple’s questions")
struct OverviewQuestionBuilderTests {
    private typealias Compliance = ComplianceTestSupport

    private let builder = OverviewQuestionBuilder(appName: "Alba")

    @Test func everyAgeRatingQuestionHasPlainWordsAndAnswers() {
        for subject in AgeRatingQuestion.allCases {
            let question = builder.question(subject)
            #expect(question.text.hasSuffix("?"), "\(subject)")
            #expect(!question.explanation.isEmpty, "\(subject)")
            #expect(Set(question.choices.map(\.id)) == Set(subject.answers.map(\.rawValue)), "\(subject)")
            #expect(question.isAgeRating)
        }
    }

    @Test func yesComesBeforeNoAndLevelsStartAtNone() {
        #expect(builder.question(.sharedLocation).choices.map(\.title) == ["Yes", "No"])
        #expect(builder.question(.profanity).choices.first?.id == AgeRatingAnswer.none.rawValue)
    }

    @Test func aYesSaysWhatItChangesAndANoNothing() throws {
        let social = builder.question(.socialMedia)
        #expect(social.choice("affirmative")?.note == "Alba’s age rating becomes 13+, and its page says it includes social media.")
        #expect(social.choice("negative")?.note == nil)
        let location = try #require(builder.question(.sharedLocation).choice("affirmative")?.note)
        #expect(location == "In Brazil, Alba’s rating becomes A16.")
    }

    @Test func aRatingThatsAlreadyHigherDoesntMove() {
        let adult = OverviewQuestionBuilder(appName: "Alba", ageRating: AgeRatingAnswers([.gambling: .affirmative]))
        #expect(adult.question(.sharedLocation).choice("affirmative")?.note == nil)
    }

    @Test func onlyTheComplianceQuestionsAYesAnswersAreAskedHere() {
        let sold = Compliance.content(sold: [Compliance.germany: [ComplianceContent.traderNotProvided], ComplianceRegion.chinaMainland: []])
        let questions = builder.questions(unanswered: [.socialMedia], compliance: Compliance.report(sold))
        #expect(questions.map(\.subject) == [.ageRating(.socialMedia), .compliance(.traderStatus)])
        #expect(questions.last?.text == "Do you sell Alba as a business in the EU?")
        #expect(questions.last?.choices.map(\.title) == ["Yes, I’m a trader", "No, I’m not a trader"])
        #expect(builder.questions(unanswered: [], compliance: nil).isEmpty)
    }

    @Test func aTraderStatusThatsGivenIsntAskedAgain() {
        let sold = Compliance.content(sold: [Compliance.germany: [ComplianceContent.traderNotProvided]])
        #expect(!OverviewQuestionBuilder.isAsked(.traderStatus, in: Compliance.report(sold, answers: ComplianceAnswers(trader: .nonTrader))))
        #expect(!OverviewQuestionBuilder.isAsked(.securityAssessment, in: Compliance.report(sold)))
    }
}
