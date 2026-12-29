//
//  SubmissionFactsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The one list of what stops a submission, shared by the version card,
/// the Submit sheet, get_release and Look for Improvements: its order, its
/// words, where each blocker opens, and that what wasn't read stops
/// nothing.
@Suite("Submission blockers")
@MainActor
struct SubmissionFactsTests {
    private let build = ReleaseBuild(id: "b", number: "212", processing: .valid)

    private var ready: SubmissionFacts {
        SubmissionFacts(
            build: build, hasReadyBuild: true, encryption: .exempt, isReviewInformationComplete: true,
            compliance: .init(toAnswer: 0, toEnter: 0), unansweredAgeRating: [],
            screenshots: .init(primary: .englishUK, displayType: .iPhone, hasAny: true)
        )
    }

    @Test func aReadyVersionHasNoBlockers() {
        #expect(ready.blockers.isEmpty)
    }

    @Test func whatWasntReadStopsNothing() {
        let unknown = SubmissionFacts(build: build, hasReadyBuild: true, encryption: .exempt)
        #expect(unknown.blockers.isEmpty)
    }

    @Test func everyBlockerInTheSheetsOrderWithItsWords() {
        var facts = ready
        facts.build = nil
        facts.encryption = nil
        facts.isReviewInformationComplete = false
        facts.compliance = .init(toAnswer: 2, toEnter: 0)
        facts.unansweredAgeRating = [.wellness, .messaging, .webAccess]
        facts.screenshots?.hasAny = false
        let blockers = facts.blockers
        #expect(blockers.map(\.id) == ["build", "encryption", "reviewInformation", "appCompliance", "ageRating", "screenshots"])
        #expect(blockers.map(\.phrase) == [
            "choose a build",
            "answer the encryption question",
            "complete the App Review information",
            "answer 2 App Compliance questions",
            "answer 3 Age Rating questions",
            "add screenshots in English (U.K.)",
        ])
    }

    @Test func oneAgeRatingQuestionIsSingular() {
        var facts = ready
        facts.unansweredAgeRating = [.wellness]
        #expect(facts.blockers.map(\.phrase) == ["answer 1 Age Rating question"])
        #expect(facts.blockers.first?.count == 1)
    }

    @Test func eachBlockerOpensItsExactPageOrQuestion() {
        #expect(SubmissionBlocker.encryption.destination == .submitSheet)
        #expect(SubmissionBlocker.build(isOneReady: false).destination == .submitSheet)
        #expect(SubmissionBlocker.ageRating(unanswered: [.wellness]).destination == .section(.appInformation, .openAppInformationPage(.ageRating)))
        #expect(SubmissionBlocker.appCompliance(toAnswer: 1, toEnter: 0).destination
            == .section(.appInformation, .openAppInformationPage(.appCompliance)))
        #expect(SubmissionBlocker.reviewInformation.destination == .section(.appInformation, .openAppInformationPage(.appReview)))
        #expect(SubmissionBlocker.whatsNew(missing: [.italian]).destination == .section(.storePage, .showLanguage("it")))
        #expect(SubmissionBlocker.screenshots(primary: .englishUK, displayType: .iPhone).destination
            == .section(.screenshots, .showScreenshotsLanguage("en-GB", displayType: .iPhone)))
    }

    /// Apple's API shows only some of App Compliance's answers, and what's
    /// missing stops sales, not App Review: it's named, but Submit goes.
    @Test func appComplianceIsNamedButDoesntStopSubmit() {
        #expect(!SubmissionBlocker.appCompliance(toAnswer: 1, toEnter: 0).stopsSubmit)
        #expect(SubmissionBlocker.ageRating(unanswered: [.wellness]).stopsSubmit)
        #expect(SubmissionBlocker.encryption.stopsSubmit)
        var facts = ready
        facts.compliance = .init(toAnswer: 0, toEnter: 3)
        #expect(facts.blockers.map(\.phrase) == ["enter 3 App Compliance answers in App Store Connect"])
    }

    @Test func theCardNamesTheVersionsBlockersWithAButton() throws {
        let ageRating = try #require(SubmissionBlocker.ageRating(unanswered: [.wellness, .messaging, .webAccess]).check(version: "1.4"))
        #expect(ageRating.kind == .ageRating)
        #expect(ageRating.title == "3 Age Rating questions have no answer")
        #expect(!ageRating.isOK)
        #expect(ageRating.buttonTitle == "Answer")
        #expect(ageRating.destination == .section(.appInformation, .openAppInformationPage(.ageRating)))
        let encryption = try #require(SubmissionBlocker.encryption.check(version: "1.4"))
        #expect(encryption.title == "Export Compliance needs an answer")
        #expect(encryption.detail.contains("1.4"))
        // The build and What's New have rows of their own.
        #expect(SubmissionBlocker.build(isOneReady: true).check(version: "1.4") == nil)
        #expect(SubmissionBlocker.whatsNew(missing: [.italian]).check(version: "1.4") == nil)
    }

    // MARK: - The Submit sheet's checks

    @Test func theSheetsChecksHaveTheirOwnMarks() {
        var facts = ready
        facts.unansweredAgeRating = [.wellness, .messaging, .webAccess]
        facts.screenshots = nil
        let screenshots = ReleaseViewModel.screenshotsCheck(facts)
        #expect(screenshots.state == .notChecked)
        #expect(screenshots.destination == .section(.screenshots, nil))
        let ageRating = ReleaseViewModel.ageRatingCheck(facts)
        #expect(ageRating.state == .missing)
        #expect(ageRating.detail == "3 questions have no answer")
        #expect(ageRating.accessibilityText == "Age Rating, missing. 3 questions have no answer")
        #expect(ReleaseViewModel.reviewCheck(facts).state == .ready)
        let compliance = ReleaseViewModel.complianceCheck(facts)
        #expect(compliance.state == .ready)
        #expect(compliance.detail == "Nothing needed where it sells")
    }

    @Test func missingScreenshotsAndComplianceSayWhat() {
        var facts = ready
        facts.screenshots?.hasAny = false
        facts.compliance = .init(toAnswer: 1, toEnter: 0)
        let screenshots = ReleaseViewModel.screenshotsCheck(facts)
        #expect(screenshots.state == .missing)
        #expect(screenshots.detail == "None in English (U.K.). App Review needs at least one set.")
        #expect(screenshots.destination == .section(.screenshots, .showScreenshotsLanguage("en-GB", displayType: .iPhone)))
        let compliance = ReleaseViewModel.complianceCheck(facts)
        #expect(compliance.state == .missing)
        #expect(compliance.detail == "1 answer needed to sell in some countries")
    }

    // MARK: - Look for Improvements

    @Test func theWatchCountsWhatItNames() {
        #expect(SubmissionBlocker.ageRating(unanswered: [.wellness, .messaging, .webAccess]).promptSummary == "3 Age Rating questions")
        #expect(SubmissionBlocker.ageRating(unanswered: [.wellness]).promptSummary == "1 Age Rating question")
        #expect(SubmissionBlocker.appCompliance(toAnswer: 2, toEnter: 0).promptSummary == "2 App Compliance answers")
        #expect(!SubmissionBlocker.build(isOneReady: true).isWatched)
        #expect(SubmissionBlocker.encryption.isWatched)
    }
}
