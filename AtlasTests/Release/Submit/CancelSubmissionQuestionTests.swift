//
//  CancelSubmissionQuestionTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Cancel Submission… asks the same everywhere: it takes everything back.
@Suite("Submit · Cancel Submission’s question")
struct CancelSubmissionQuestionTests {
    private typealias Fixtures = SubmitFixtures

    @Test func aReviewOfSeveralThingsSaysAllComesBack() {
        let submission = Fixtures.together(mood: .readyForReview)
        let question = CancelSubmissionQuestion(submission, facts: Fixtures.facts([], version: nil, submissions: [submission]))
        #expect(question.title == "Take 1.4 and 4 more back from App Review?")
        #expect(question.message == "Everything in this review comes back. What Apple already accepted has to be submitted again.")
    }

    @Test func aVersionAloneCanBeEditedAgain() {
        let question = CancelSubmissionQuestion(name: "1.4")
        #expect(question.title == "Take 1.4 back from App Review?")
        #expect(question.message == "You can edit 1.4 again. Submitting it later starts the review over.")
    }

    @Test func aPageAloneSaysNothingOfAVersion() {
        let submission = Fixtures.review("alone", [(Fixtures.part(Fixtures.diary), .readyForReview)])
        let question = CancelSubmissionQuestion(submission, facts: Fixtures.facts([], version: nil, submissions: [submission]))
        #expect(question.title == "Take Private diary back from App Review?")
        #expect(question.message == "Submitting it later starts the review over.")
    }
}
