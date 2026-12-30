//
//  SubmitQuestionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What's asked before the list, one question at a time, and what isn't
/// asked there: it's fixed on its page.
@Suite("Submit · Questions")
struct SubmitQuestionTests {
    private func row(_ locale: StoreLocale, _ state: WhatsNewRow.State = .missing) -> WhatsNewRow {
        WhatsNewRow(locale: locale, text: "", state: state)
    }

    private func questions(_ blockers: [SubmissionBlocker], rows: [WhatsNewRow] = []) -> [SubmitQuestion] {
        SubmitQuestion.all(blockers: blockers, whatsNew: rows) { unanswered in
            unanswered.map { OverviewQuestion(subject: .ageRating($0), text: "Question", explanation: "", choices: []) }
        }
    }

    @Test func eachMissingLanguageIsItsOwnQuestionInOrder() {
        let asked = questions([.whatsNew(missing: [.italian, .swedish]), .encryption], rows: [row(.italian), row(.swedish)])
        #expect(asked == [.whatsNew(.italian), .whatsNew(.swedish), .encryption])
        #expect(Set(asked.map(\.id)).count == 3)
    }

    @Test func everyAgeRatingQuestionIsAsked() {
        let unanswered = Array(AgeRatingQuestion.allCases.prefix(2))
        #expect(questions([.ageRating(unanswered: unanswered)]).count == 2)
    }

    /// Writing What's New in many languages belongs on the Store Page.
    @Test func manyEmptyLanguagesArentAskedHere() {
        let locales: [StoreLocale] = [.italian, .swedish, .danish, .finnish]
        let rows = locales.map { row($0) }
        let blocker = SubmissionBlocker.whatsNew(missing: locales)
        #expect(questions([blocker], rows: rows).isEmpty)
        #expect(!SubmitQuestion.isAsked(blocker, rows: rows))
        let three = SubmissionBlocker.whatsNew(missing: Array(locales.prefix(SubmitQuestion.writtenHere)))
        #expect(SubmitQuestion.isAsked(three, rows: rows))
    }

    @Test func whatHasAPageOfItsOwnIsntAsked() {
        let blockers: [SubmissionBlocker] = [.build(isOneReady: false), .reviewInformation, .appCompliance(toAnswer: 1, toEnter: 0)]
        #expect(questions(blockers).isEmpty)
        #expect(!blockers.contains { SubmitQuestion.isAsked($0, rows: []) })
        #expect(SubmitQuestion.isAsked(.encryption, rows: []))
    }
}
