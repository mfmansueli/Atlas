//
//  OverviewDueAnswersTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The version card of an app Apple wants age rating answers from by a
/// day, with nothing being prepared.
@Suite("Overview · answers with Apple’s date")
struct OverviewDueAnswersTests {
    private typealias Support = OverviewTestSupport
    /// "January 12" or "12 January", as this Mac writes it.
    private let lastDay = AgeRatingDeadline.lastDay().formatted(.dateTime.month(.wide).day())

    private func due(_ phase: ReleasePhase, answered: Int = 0) -> OverviewVersionContent {
        Support.content(phase) { facts in
            facts.ageRatingDeadline = AgeRatingDeadline(unanswered: AgeRatingDeadline.questions, now: Support.now)
            let builder = OverviewQuestionBuilder(appName: Support.appName)
            facts.questions = AgeRatingDeadline.questions.map(builder.question)
            for question in facts.questions.prefix(answered) { facts.answers[question.id] = AgeRatingAnswer.negative.rawValue }
        }
    }

    @Test func aLiveAppAsksForThem() throws {
        let content = due(.live)
        #expect(content.title == "1.2.2 is on the App Store")
        #expect(content.sentence == "Everyone gets it now. Apple needs 2 answers by \(lastDay).")
        #expect(content.buttons.map(\.title) == ["See Reviews of 1.2.2", "Edit for 1.2.3", "Answer 2 Questions…"])
        #expect(content.buttons.filter(\.isPrimary).map(\.action) == [.answerQuestions])
        let row = try #require(content.groups.first?.rows.first)
        #expect(content.groups.first?.title == "Apple needs this")
        #expect(row.line == "2 questions, due by \(lastDay)")
        #expect(row.detail?.why == "Apple wants these from every app by \(lastDay), with or without an update.")
        #expect(row.detail?.next == "About location and dating. Yes or no is enough.")
        #expect(row.detail?.action == .answerQuestions)
    }

    @Test func answersNotSavedYetAreChecked() {
        #expect(due(.live, answered: 1).buttons.last?.title == "Continue…")
        #expect(due(.live, answered: 2).buttons.last?.title == "Check Answers…")
    }

    /// Another button leads there; the row still asks.
    @Test(arguments: [ReleasePhase.pendingDeveloperRelease, .phased(day: 3, isPaused: true), .rejected, .accepted])
    func otherPhasesKeepTheirButton(_ phase: ReleasePhase) {
        let content = due(phase)
        #expect(content.groups.first?.id == "needs")
        #expect(content.buttons.allSatisfy { $0.action != .answerQuestions })
        #expect(content.buttons.count { $0.isPrimary } <= 1)
    }

    @Test func aVersionBeingPreparedNamesTheDayInItsRow() {
        let content = Support.content { facts in
            facts.questions = Support.questions
            facts.blockers = Support.questionBlockers
            facts.ageRatingDeadline = AgeRatingDeadline(unanswered: Support.newQuestions, now: Support.now)
        }
        #expect(content.groups.first?.rows.first?.line == "3 questions, 2 due by \(lastDay)")
        #expect(content.buttons.map(\.title) == ["Answer 4 Questions…"])
    }

    @Test func withoutThemNothingChanges() {
        #expect(Support.content(.live).groups.isEmpty)
    }
}
