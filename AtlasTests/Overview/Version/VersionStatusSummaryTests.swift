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

    @Test func aBuildAppleIsProcessingIsntMissing() {
        let summary = preparing(.init(build: true, isProcessingBuild: true))
        #expect(summary.text == "Processing build")
        #expect(summary.action == nil)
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
        #expect(summary(.waitingForReview).text == "Waiting for Review")
        #expect(summary(.inReview).text == "In Review")
        #expect(summary(.accepted).text == "Accepted, not out yet")
        #expect(summary(.accepted).action == nil)
        #expect(summary(.inReview).action == nil)
        #expect(summary(.rejected).action == .fix)
        #expect(summary(.rejected).tone == .bad)
        #expect(summary(.rejected).text == "Rejected by App Review")
        #expect(summary(.pendingDeveloperRelease).text == "Approved · ready to release")
        #expect(summary(.pendingDeveloperRelease).action == .release)
        #expect(summary(.pendingAppleRelease).text == "Approved · Apple releases it")
        #expect(summary(.pendingAppleRelease).action == nil)
        #expect(summary(.phased(day: 3, isPaused: false)).text == "Rolling out · day 3 of 7")
        #expect(summary(.phased(day: 3, isPaused: true)).tone == .warning)
        #expect(summary(.live).text == "On the App Store")
    }

    /// "Ready to release" would be wrong: Apple does it that day.
    @Test func aVersionApprovedForADaySaysTheDay() {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let summary = VersionStatusSummary(versionString: "1.4", phase: .pendingAppleRelease, releaseDate: date)
        #expect(summary.text == "Approved · out on \(date.formatted(.dateTime.day().month(.abbreviated)))")
        #expect(VersionStatusSummary(versionString: "1.4", phase: .pendingDeveloperRelease, releaseDate: date).text == "Approved · ready to release")
    }
}
