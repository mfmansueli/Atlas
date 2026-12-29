//
//  VersionStatusSummaryTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: the sidebar's version card says in two words what the
/// Overview's card says, and its button does the same.
@Suite("Sidebar version card")
struct VersionStatusSummaryTests {
    private func preparing(_ needs: VersionStatusSummary.Needs) -> VersionStatusSummary {
        VersionStatusSummary(versionString: "1.2.2", phase: .prepare).preparing(needs)
    }

    @Test func answersThatAreLeftAskForThem() {
        let four = preparing(.init(answers: 4))
        #expect(four.text == "4 answers left")
        #expect(four.action == .answer)
        #expect(four.action?.title == "Answer…")
        #expect(four.tone == .warning)
        #expect(preparing(.init(answers: 1)).text == "1 answer left")
        let unsaved = preparing(.init(hasAnswersToSave: true))
        #expect(unsaved.text == "Answers not saved")
        #expect(unsaved.action == .answer)
    }

    @Test func otherThingsCountWithTheQuestionsAsOne() {
        #expect(preparing(.init(others: 1)).text == "1 thing left")
        let three = preparing(.init(answers: 4, others: 2))
        #expect(three.text == "3 things left")
        #expect(three.action == .submit)
    }

    @Test func aVersionWithoutABuildHasNoButton() {
        let summary = preparing(.init(build: true, answers: 4))
        #expect(summary.text == "Needs a build")
        #expect(summary.action == nil)
        #expect(summary.tone == .neutral)
    }

    @Test func risksDontStopItButItIsntReady() {
        #expect(preparing(.init(hasRisks: true)).text == "Can be submitted")
        #expect(preparing(.init()).text == "Ready to submit")
        #expect(preparing(.init()).action == .submit)
        #expect(preparing(.init()).tone == .active)
    }

    @Test func eachPhaseHasItsWordAndButton() {
        func summary(_ phase: ReleasePhase) -> VersionStatusSummary { VersionStatusSummary(versionString: "1.4", phase: phase) }
        #expect(summary(.prepare).text == "Not submitted yet")
        #expect(summary(.prepare).accessibilityText == "Version 1.4, Not submitted yet")
        #expect(summary(.waitingForReview).text == "In review")
        #expect(summary(.inReview).text == "In review")
        #expect(summary(.inReview).action == nil)
        #expect(summary(.rejected).action == .fix)
        #expect(summary(.rejected).tone == .bad)
        #expect(summary(.pendingDeveloperRelease).text == "Approved")
        #expect(summary(.pendingDeveloperRelease).action == .release)
        #expect(summary(.pendingAppleRelease).action == nil)
        #expect(summary(.phased(day: 3, isPaused: false)).text == "Rolling out · day 3 of 7")
        #expect(summary(.phased(day: 3, isPaused: true)).tone == .warning)
        #expect(summary(.live).text == "On the App Store")
    }
}
