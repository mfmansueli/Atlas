//
//  NextUpSourcesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Each source of the Overview’s list and the menu bar, in board 105’s words.
@Suite("Next up · sources")
struct NextUpSourcesTests {
    private let now = Date(timeIntervalSince1970: 1_795_962_720)
    private var context: NextUpContext { NextUpContext(appID: "app", appName: "Alba", primaryLocale: "en-US", now: now) }

    private func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: now) ?? now
    }

    // MARK: - Blockers

    @Test func aVersionWithAnswersToGiveLeads() throws {
        let source = BlockerNextUpSource(versionString: "1.2.2", blockers: [.ageRating(unanswered: [.socialMedia])])
        let entry = try #require(source.entries(in: context).first)
        #expect(entry.title == "Answer 1 question to submit 1.2.2")
        #expect(entry.impact == .blocksAppReview)
        #expect(entry.row.line == "Apple needs this")
        #expect(entry.menuDetail == "Apple needs this")
    }

    @Test func nothingBlockedIsNothing() {
        #expect(BlockerNextUpSource(versionString: "1.2.2", blockers: []).entries(in: context).isEmpty)
    }

    /// A filing China mainland asks for doesn't stop App Review: the menu
    /// bar counts the questions the version card asks.
    @Test func onlyTheQuestionsTheCardAsksCount() throws {
        let compliance = SubmissionBlocker.appCompliance(toAnswer: 3, toEnter: 0, asked: 1)
        let asked = BlockerNextUpSource(versionString: "1.2.2", blockers: [compliance, .ageRating(unanswered: [.socialMedia, .sharedLocation])])
        #expect(try #require(asked.entries(in: context).first).title == "Answer 3 questions to submit 1.2.2")
        let filing = SubmissionBlocker.appCompliance(toAnswer: 2, toEnter: 0)
        #expect(BlockerNextUpSource(versionString: "1.2.2", blockers: [filing]).entries(in: context).isEmpty)
    }

    @Test func answersCountInTheSectionThatTakesThem() {
        let counts = SubmissionBlocker.sectionCounts([.appCompliance(toAnswer: 3, toEnter: 0, asked: 1), .encryption, .reviewInformation])
        #expect(counts[.appInformation] == 2)
        #expect(counts.count == 1)
        #expect(SubmissionBlocker.sectionCounts([.appCompliance(toAnswer: 2, toEnter: 0)]).isEmpty)
    }

    // MARK: - Review & Push

    private func price(daysAgo days: Int) -> PendingChange {
        PendingChange(
            id: PriceChangeFactory.changeID(productID: "annual", territoryID: "USA"), appID: "app", section: .subscriptionPricing, group: "",
            title: "United States", flagRegion: "US", oldValue: "$4.99", newValue: "$1.99", deltaPercent: -60, requests: [], createdAt: daysAgo(days)
        )
    }

    @Test func aPriceWaitingSaysTheCutAndHowLong() throws {
        let entries = WaitingChangesNextUpSource(changes: [price(daysAgo: 6)]).entries(in: context)
        let entry = try #require(entries.first)
        #expect(entry.title == "Send your US price cut")
        #expect(entry.row.line == "$4.99 → $1.99 · you made it 6 days ago")
        #expect(entry.row.detail?.why?.hasSuffix("People in the US still pay $4.99.") == true)
        #expect(entry.impact == .revenue)
        #expect(entry.isMade)
        #expect(entry.row.detail?.action == .effect(.reviewPush))
    }

    @Test func aChangeQueuedTodayIsntWaitingYet() {
        #expect(WaitingChangesNextUpSource(changes: [price(daysAgo: 0)]).entries(in: context).isEmpty)
    }

    @Test func manyPricesAreOneRow() {
        var other = price(daysAgo: 2)
        other.id = PriceChangeFactory.changeID(productID: "annual", territoryID: "DEU")
        let entries = WaitingChangesNextUpSource(changes: [price(daysAgo: 6), other]).entries(in: context)
        #expect(entries.map(\.title) == ["Send your 2 price changes"])
        #expect(entries.first?.row.line == "The first was made 6 days ago")
    }

    // MARK: - Suggestions

    private func suggestion(_ id: String, locale: String, field: ListingField, daysAgo days: Int = 1) -> FieldSuggestion {
        FieldSuggestion(
            id: id, appID: "app", target: SuggestionTarget(.storePage(locale: locale), field: field.rawValue), value: "v", reason: "r",
            source: .assistant(client: "Claude Code"), createdAt: daysAgo(days)
        )
    }

    @Test func aFieldSuggestedInManyLanguagesIsOneDecision() throws {
        let suggestions = ["de-DE", "fr-FR", "it", "es-ES"].map { suggestion("w.\($0)", locale: $0, field: .whatsNew) }
        let entries = SuggestionsNextUpSource(suggestions: suggestions).entries(in: context)
        let entry = try #require(entries.first)
        #expect(entries.count == 1)
        #expect(entry.title == "Use the new What’s New in 4 languages")
        let detail = try #require(entry.row.detail)
        #expect(detail.actionTitle == "Accept All 4")
        #expect(detail.action == .effect(.acceptSuggestions(suggestions.map(\.id))))
        #expect(detail.more?.contains("Italian") == true)
        #expect(detail.source?.assistant == "Claude Code")
        #expect(entry.row.tone == .ai)
    }

    @Test func fewSuggestionsGoByLanguage() throws {
        let suggestions = [
            suggestion("s", locale: "pt-BR", field: .subtitle, daysAgo: 4), suggestion("k", locale: "pt-BR", field: .keywords, daysAgo: 4),
        ]
        let entry = try #require(SuggestionsNextUpSource(suggestions: suggestions).entries(in: context).first)
        #expect(entry.title == "Read new texts in Portuguese (Brazil)")
        #expect(entry.row.line == "Subtitle and keywords are written")
        #expect(entry.row.detail?.next?.contains("Claude Code wrote them 4 days ago.") == true)
        #expect(entry.row.detail?.actionTitle == "Read Both")
        #expect(entry.row.detail?.action == .effect(.open(.storePage, .showLanguage("pt-BR"))))
    }

    // MARK: - Section counts, replies, findings

    @Test func sectionCountsGoWhereTheirMoneyOrReachIs() {
        let entries = SectionCountsNextUpSource(counts: [.subscriptionPricing: 3, .screenshots: 2, .storePage: 9], date: now).entries(in: context)
        #expect(entries.map(\.id) == ["section.subscriptionPricing", "section.screenshots"])
        #expect(entries.map(\.impact) == [.revenue, .reach])
        #expect(entries.first?.title == "Read 3 suggestions in Pricing")
        #expect(entries.first?.menuDetail == "Nothing changes until you accept them")
        #expect(SectionCountsNextUpSource.line(1) == "Nothing changes until you accept it")
    }

    @Test func repliesWaitingAreOneItem() {
        let entries = ReviewRepliesNextUpSource(count: 2, date: now).entries(in: context)
        #expect(entries.map(\.title) == ["Answer 2 reviews"])
        #expect(entries.first?.menuDetail == "The replies are written; you send them")
        #expect(ReviewRepliesNextUpSource(count: 0, date: now).entries(in: context).isEmpty)
    }

    @Test func findingsSitWhereTheirFixIs() {
        #expect(FindingsNextUpSource.impact(of: .pricing) == .revenue)
        #expect(FindingsNextUpSource.impact(of: .screenshots) == .reach)
        #expect(FindingsNextUpSource.impact(of: .stability) == .polish)
    }

    /// Only three have room: a step nobody passes and a version that crashes
    /// have no size, and still come before the largest.
    @Test func whatStopsOrBreaksTheAppIsNeverLeftOutForItsSize() {
        func finding(_ id: String, _ action: FindingAction, gain: Double? = nil, source: FindingSource = .builtIn) -> AnalyticsFinding {
            AnalyticsFinding(id: id, source: source, title: id, why: "", sureness: .sure, surenessDetail: "", action: action, date: now, gain: gain)
        }
        let entries = FindingsNextUpSource(findings: [
            finding("step.pageViews", .screenshots(locale: nil), gain: 90), finding("territory.downloads.DE", .storePage(locale: "de-DE"), gain: 300),
            finding("zero.trials", .inAppTexts), finding("stability.crashes.1.4", .stability),
            finding("zero.assistant", .retention, source: .assistant("Claude Code")),
        ]).entries(in: context)
        #expect(Set(entries.map(\.title)) == ["zero.trials", "stability.crashes.1.4", "territory.downloads.DE"])
        #expect(entries.last?.title == "territory.downloads.DE")
        // With revenue, not with what's left to polish.
        let crash = entries.first { $0.title == "stability.crashes.1.4" }
        #expect(crash?.impact == .revenue)
        #expect(entries.last?.impact == .reach)
    }

    @Test func aRiskInTheWayBlocksAndTheRestIsPolish() {
        let report = ReviewRiskReport(
            appID: "app", appName: "Alba", checkedAt: now, versionString: "1.2.2",
            risks: [OverviewTestSupport.whatsNewRisk(), OverviewTestSupport.risk(.storeTexts, "a", level: .check)], notChecked: []
        )
        let entries = ReviewRiskNextUpSource(report: report).entries(in: context)
        #expect(entries.map(\.impact) == [.blocksAppReview, .polish])
        #expect(entries.map { $0.row.detail?.canPutOff } == [false, true])
    }

    @Test func ageIsInCalendarDays() {
        #expect(NextUpAge.text(0) == "today")
        #expect(NextUpAge.text(1) == "1 day ago")
        #expect(NextUpAge.text(6) == "6 days ago")
        #expect(NextUpAge.days(since: daysAgo(6), now: now) == 6)
    }
}
