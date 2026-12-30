//
//  AgeRatingDeadlineNextUpTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Next up and the sidebar with the answers Apple wants by a day.
@MainActor
@Suite("Next up · answers with Apple’s date")
struct AgeRatingDeadlineNextUpTests {
    private let now = AgeRatingDeadlineTests.day(12, 30, 2026)
    /// "January 12", the way this Mac writes it.
    private let lastDay = AgeRatingDeadline.lastDay().formatted(.dateTime.month(.wide).day())
    private let app = StoreApp(id: "alba", name: "Alba", bundleID: "dev.example.alba", sku: nil, primaryLocale: "en-US")
    private var deadline: AgeRatingDeadline? { AgeRatingDeadline(unanswered: AgeRatingDeadline.questions, now: now) }

    private func snapshot(blocked: NextUpGatherer.Blocked?, risks: ReviewRiskCenter = ReviewRiskCenter()) -> NextUpSnapshot {
        let gatherer = NextUpGatherer(
            changes: ChangeQueue(), suggestions: FieldSuggestionStore(), analytics: nil, reviews: nil, risks: risks, plans: GrowPlanStore(),
            appChanges: ChangeAppStore()
        )
        return gatherer.snapshot(for: app, primaryLocale: nil, blocked: blocked, deadline: deadline, now: now)
    }

    @Test func anAppWithNothingStartedHasItsLine() throws {
        let entry = try #require(snapshot(blocked: nil).entries.first)
        #expect(entry.title == "Answer 2 age rating questions by \(lastDay)")
        #expect(entry.menuDetail == "Apple needs this by \(lastDay)")
        #expect(entry.impact == .blocksAppReview)
        #expect(entry.row.action == .destination(.section(.appInformation, .openAppInformationPage(.ageRating))))
    }

    @Test func aBlockedVersionSaysItOnce() {
        let blocked = NextUpGatherer.Blocked(versionString: "1.2.2", blockers: [.ageRating(unanswered: AgeRatingDeadline.questions)])
        let entries = snapshot(blocked: blocked).entries
        #expect(entries.map(\.title) == ["Answer 2 questions to submit 1.2.2"])
        #expect(entries.first?.menuDetail == "Apple needs this by \(lastDay)")
    }

    @Test func aVersionThatWaitsOnSomethingElseKeepsBoth() {
        let entries = snapshot(blocked: NextUpGatherer.Blocked(versionString: "1.2.2", blockers: [.reviewInformation])).entries
        #expect(entries.count == 2)
        #expect(entries.contains { $0.id == "ageRating.deadline" })
    }

    @Test func theRiskThatSaysTheSameIsHidden() {
        let risk = OverviewTestSupport.risk(.ageRating, "unanswered", level: .blocksReview)
        let report = ReviewRiskReport(appID: app.id, appName: app.name, checkedAt: now, versionString: "1.2", risks: [risk], notChecked: [])
        let context = NextUpContext(appID: app.id, appName: app.name, primaryLocale: nil, now: now)
        #expect(ReviewRiskNextUpSource(report: report).entries(in: context).count == 1)
        #expect(ReviewRiskNextUpSource(report: report, hidesUnansweredAgeRating: true).entries(in: context).isEmpty)
    }

    // MARK: - Sidebar

    @Test func theSidebarCountsThemInAmberWithTheDay() {
        let counts = SectionBadgeCounts([.appInformation: 3], due: deadline)
        #expect(counts.blockerCount(for: .appInformation) == 2)
        #expect(counts.blockerCount(for: .storePage) == 0)
        #expect(counts.accessibilityText(for: .appInformation) == "App Information, 2 answers due by \(lastDay)")
        #expect(counts.accessibilitySummary == "App Information, 2 answers due by \(lastDay)")
    }

    @Test func whatStopsAVersionSpeaksFirst() {
        let counts = SectionBadgeCounts(blockers: [.appInformation: 4], due: deadline)
        #expect(counts.blockerCount(for: .appInformation) == 4)
        #expect(counts.accessibilityText(for: .appInformation) == "App Information, 4 answers block App Review")
    }
}
