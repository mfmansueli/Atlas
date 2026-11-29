//
//  NextUpSourcesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 97: each source of Next up, in the board's words.
@Suite("Next up · sources")
struct NextUpSourcesTests {
    private let now = Date(timeIntervalSince1970: 1_795_962_720)
    private var context: NextUpContext { NextUpContext(appID: "app", appName: "Alba", primaryLocale: "en-US", now: now) }

    private func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: now) ?? now
    }

    // MARK: - Blockers

    @Test func aVersionWithAnswersToGiveLeads() throws {
        let source = BlockerNextUpSource(versionString: "1.2.2", blockers: [.appCompliance(toAnswer: 1, toEnter: 0), .ageRating(unanswered: [])])
        let entry = try #require(source.entries(in: context).first)
        #expect(entry.title == "1.2.2 can’t be submitted")
        #expect(entry.impact == .blocksAppReview)
        #expect(entry.pills.map(\.text) == ["1 answer"])
        #expect(entry.action.title == "Answer…")
        #expect(BlockerNextUpSource.answersText(4) == "4 answers")
    }

    @Test func nothingBlockedIsNothing() {
        #expect(BlockerNextUpSource(versionString: "1.2.2", blockers: []).entries(in: context).isEmpty)
    }

    @Test func answersCountInTheSectionThatTakesThem() {
        let counts = SubmissionBlocker.sectionCounts([.appCompliance(toAnswer: 3, toEnter: 0), .encryption, .reviewInformation])
        #expect(counts[.appInformation] == 4)
        #expect(counts.count == 1)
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
        #expect(entry.title == "US price −60% waiting 6 days")
        #expect(entry.why?.hasPrefix("$4.99 → $1.99 has been in Review & Push since") == true)
        #expect(entry.impact == .revenue)
        #expect(entry.pills.map(\.text) == ["Not pushed"])
        #expect(entry.action.effect == .reviewPush)
    }

    @Test func aChangeQueuedTodayIsntWaitingYet() {
        #expect(WaitingChangesNextUpSource(changes: [price(daysAgo: 0)]).entries(in: context).isEmpty)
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
        #expect(entry.title == "What’s New suggested in 4 languages")
        #expect(entry.action.title == "Accept All 4")
        #expect(entry.action.effect == .acceptSuggestions(suggestions.map(\.id)))
        #expect(entry.examples?.all.count == 4)
        #expect(entry.source == "Claude Code")
    }

    @Test func fewSuggestionsGoByLanguage() throws {
        let suggestions = [
            suggestion("s", locale: "pt-BR", field: .subtitle, daysAgo: 4), suggestion("k", locale: "pt-BR", field: .keywords, daysAgo: 4),
        ]
        let entry = try #require(SuggestionsNextUpSource(suggestions: suggestions).entries(in: context).first)
        #expect(entry.title.hasSuffix("subtitle and keywords suggested 4 days ago"))
        #expect(entry.action.title == "Review")
        #expect(entry.action.effect == .open(.storePage, .showLanguage("pt-BR")))
    }

    // MARK: - Section counts, replies, findings

    @Test func sectionCountsGoWhereTheirMoneyOrReachIs() {
        let entries = SectionCountsNextUpSource(counts: [.subscriptionPricing: 3, .screenshots: 2, .storePage: 9], date: now).entries(in: context)
        #expect(entries.map(\.id) == ["section.subscriptionPricing", "section.screenshots"])
        #expect(entries.map(\.impact) == [.revenue, .reach])
        #expect(entries.first?.title == "3 suggestions in Pricing")
    }

    @Test func repliesWaitingAreOneItem() {
        let entries = ReviewRepliesNextUpSource(count: 2, date: now).entries(in: context)
        #expect(entries.map(\.title) == ["2 reviews need a reply"])
        #expect(entries.first?.menuDetail == "Replies are suggested · Review")
        #expect(ReviewRepliesNextUpSource(count: 0, date: now).entries(in: context).isEmpty)
    }

    @Test func findingsSitWhereTheirFixIs() {
        #expect(FindingsNextUpSource.impact(of: .pricing) == .revenue)
        #expect(FindingsNextUpSource.impact(of: .screenshots) == .reach)
        #expect(FindingsNextUpSource.impact(of: .stability) == .polish)
    }

    @Test func examplesNameThreeThenCount() {
        let examples = ReviewRiskNextUpSource.examples(["de-DE", "fr-FR", "it", "es-ES", "ja"])
        #expect(examples.summary.hasSuffix("and 2 more"))
        #expect(examples.all.count == 5)
    }
}
