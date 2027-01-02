//
//  SectionBadgeCountsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The counts beside the sections in the sidebar: which sections have
/// one, the cap, and what VoiceOver hears.
@MainActor
@Suite("SectionBadgeCounts")
struct SectionBadgeCountsTests {
    @Test func aSectionWithoutSuggestionsHasNoBadge() {
        let counts = SectionBadgeCounts([.storePage: 0])
        #expect(counts.text(for: .storePage) == nil)
        #expect(counts.text(for: .overview) == nil)
    }

    @Test func theTextStopsAt99ButVoiceOverHearsTheExactCount() {
        let counts = SectionBadgeCounts([.storePage: 99, .appInformation: 100])
        #expect(counts.text(for: .storePage) == "99")
        #expect(counts.text(for: .appInformation) == "99+")
        #expect(counts.accessibilitySummary == "Store Page, 99 suggestions to review. App Information, 100 suggestions to review")
    }

    @Test func oneSuggestionIsSingular() {
        #expect(SectionBadgeCounts([.storePage: 1]).accessibilitySummary == "Store Page, 1 suggestion to review")
    }

    @Test func noSuggestionsIsSaidSo() {
        #expect(SectionBadgeCounts().accessibilitySummary == "No suggestions to review")
    }

    @Test func eachAreaCountsTowardItsOwnSectionForThatAppOnly() {
        let store = FieldSuggestionStore()
        let claude = SuggestionSource.assistant(client: "Claude Code")
        store.add(appID: "1", target: .storePage(.englishUS, .whatsNew), value: "a", reason: "", source: claude)
        store.add(appID: "1", target: .storePage(.german, .whatsNew), value: "b", reason: "", source: claude)
        store.add(appID: "1", target: .appInformation(.copyright), value: "c", reason: "", source: claude)
        store.add(appID: "2", target: .storePage(.englishUS, .whatsNew), value: "d", reason: "", source: claude)

        let counts = SectionBadgeCounts(appID: "1", suggestions: store)
        #expect(counts.count(for: .storePage) == 2)
        #expect(counts.count(for: .appInformation) == 1)
        #expect(counts.count(for: .subscriptionPricing) == 0)
    }

    /// While the Store Page reads for the first time, no number that then
    /// changes; the others keep theirs.
    @Test func aSectionStillCheckingHasNoCount() {
        let store = FieldSuggestionStore()
        let claude = SuggestionSource.assistant(client: "Claude Code")
        store.add(appID: "1", target: .storePage(.englishUS, .whatsNew), value: "a", reason: "", source: claude)
        store.add(appID: "1", target: .appInformation(.copyright), value: "b", reason: "", source: claude)
        let counts = SectionBadgeCounts(appID: "1", suggestions: store, checking: [.storePage])
        #expect(counts.count(for: .storePage) == 0)
        #expect(counts.count(for: .appInformation) == 1)
    }

    /// App Compliance's suggested answers count toward App Information,
    /// and suggested product pages toward Product Pages.
    @Test func complianceAnswersAndProductPagesCountTowardTheirSections() {
        let extras = SectionBadgeCounts.Extras(complianceAnswers: 3, productPages: 2)
        let counts = SectionBadgeCounts(appID: "1", suggestions: FieldSuggestionStore(), extras: extras)
        #expect(counts.count(for: .appInformation) == 3)
        #expect(counts.count(for: .productPages) == 2)
    }

    #if DEBUG
    /// Before App Information is opened, its count is the suggestions kept
    /// on this Mac.
    @Test func complianceCountsTheKeptSuggestionsBeforeTheSectionReads() {
        let notes = InMemoryAppInformationNotesStore()
        var kept = notes.notes(for: "1")
        kept.complianceSuggestions = SampleAppInformationContent.complianceSuggestions
        notes.setNotes(kept, for: "1")
        let count = SectionBadgeCounts.complianceCount(appID: "1", model: nil, notes: notes)
        #expect(count == SampleAppInformationContent.complianceSuggestions.count)
        #expect(SectionBadgeCounts.complianceCount(appID: "2", model: nil, notes: notes) == 0)
    }
    #endif

    @Test func everySectionTogetherIsTheSidebarsNumber() {
        let counts = SectionBadgeCounts([.storePage: 4, .appInformation: 2, .subscriptionPricing: 1])
        #expect(counts.total == 7)
        #expect(SectionBadgeCounts().total == 0)
    }

    #if DEBUG
    @Test func captionsAndPricesCountTowardTheirSections() {
        let center = ScreenshotsDocumentCenter(diskStore: nil)
        center.didSave(ScreenshotsSampleDocuments.standard, appID: "1")
        let counts = SectionBadgeCounts(appID: "1", suggestions: FieldSuggestionStore(), screenshots: center, pricing: 2)
        #expect(counts.count(for: .screenshots) == 3)
        #expect(counts.count(for: .subscriptionPricing) == 2)
        #expect(counts.total == 5)
        #expect(SectionBadgeCounts(appID: "2", suggestions: FieldSuggestionStore(), screenshots: center).total == 0)
    }

    @Test func pricingHasNoneWhenTheAppKeepsItsPrices() {
        let summaries = AppSummaryStore(services: .debug)
        summaries.setPricingSuggestionCount(3, for: "1")
        let modes = PricingModeStore(defaults: nil, modes: ["1": .keepPrices])
        #expect(SectionBadgeCounts.pricingCount(appID: "1", summaries: summaries, modes: modes, changes: ChangeQueue(), retention: RetentionDraftStore()) == 0)
    }

    @Test func pricingUsesItsExactCountOnceItReadEveryProduct() {
        let summaries = AppSummaryStore(services: .debug)
        let modes = PricingModeStore(defaults: nil)
        // Nothing read yet: no number.
        #expect(SectionBadgeCounts.pricingCount(appID: "1", summaries: summaries, modes: modes, changes: ChangeQueue(), retention: RetentionDraftStore()) == 0)
        summaries.setPricingSuggestionCount(3, for: "1")
        #expect(SectionBadgeCounts.pricingCount(appID: "1", summaries: summaries, modes: modes, changes: ChangeQueue(), retention: RetentionDraftStore()) == 3)
        summaries.invalidate("1")
        #expect(summaries.pricingSuggestionCounts["1"] == nil)
    }

    /// Prices that likely hold people back in the app's summary aren't a
    /// count: a guess would change as Pricing opens.
    @Test func theSummaryAloneSaysNoPricingCount() async {
        let app = DebugFixtures.lumen
        let summaries = AppSummaryStore(services: .debug)
        await summaries.load(app)
        #expect((summaries.pricing[app.id]?.value?.heldBackTerritoryCount ?? 0) > 0)
        let count = SectionBadgeCounts.pricingCount(
            appID: app.id, summaries: summaries, modes: PricingModeStore(defaults: nil), changes: ChangeQueue(), retention: RetentionDraftStore()
        )
        #expect(count == 0)
    }

    /// A shorter retention wording an assistant suggested counts toward
    /// Pricing, as the Overview's Pricing row counts it, for that app only
    /// and even when the app keeps its prices.
    @Test func pricingCountsSuggestedRetentionMessages() {
        let summaries = AppSummaryStore(services: .debug)
        let modes = PricingModeStore(defaults: nil, modes: ["1": .keepPrices])
        let retention = RetentionDraftStore()
        let suggestion = RetentionSuggestion(messageID: "draft-1", locale: "de-DE", body: "Kurz.", client: "Claude Code")
        retention.suggest(suggestion, appID: "1")
        #expect(SectionBadgeCounts.pricingCount(appID: "1", summaries: summaries, modes: modes, changes: ChangeQueue(), retention: retention) == 1)
        #expect(SectionBadgeCounts.pricingCount(appID: "2", summaries: summaries, modes: modes, changes: ChangeQueue(), retention: retention) == 0)
        retention.removeSuggestion(appID: "1", messageID: "draft-1", locale: "de-DE")
        #expect(SectionBadgeCounts.pricingCount(appID: "1", summaries: summaries, modes: modes, changes: ChangeQueue(), retention: retention) == 0)
    }
    #endif

    /// An assistant's idea for how people pay counts until it waits in
    /// Review & Push, also when the app keeps its prices.
    #if DEBUG
    @Test func waysToPaySuggestionsCountTowardPricing() {
        let summaries = AppSummaryStore(services: .debug)
        let modes = PricingModeStore(defaults: nil, modes: ["1": .keepPrices])
        let ways = WaysToPaySuggestionStore()
        ways.add(DebugWaysToPay.suggestion(.monthly, productID: "year"), for: "1")
        ways.add(DebugWaysToPay.suggestion(.groups, productID: "year"), for: "1")
        func count(_ appID: String) -> Int {
            SectionBadgeCounts.pricingCount(
                appID: appID, summaries: summaries, modes: modes, changes: ChangeQueue(), retention: RetentionDraftStore(), waysToPay: ways
            )
        }
        #expect(count("1") == 2)
        #expect(count("2") == 0)
    }
    #endif

    /// A price test without its old prices isn't AI's: it needs the person,
    /// so it's amber and isn't in the purple count.
    @Test func aPriceTestWithoutItsOldPricesIsAmber() {
        let extras = SectionBadgeCounts.Extras(blockers: [.appInformation: 1], oldPricesMissing: 1)
        let counts = SectionBadgeCounts(appID: "1", suggestions: FieldSuggestionStore(), extras: extras)
        #expect(counts.amberCount(for: .subscriptionPricing) == 1)
        #expect(counts.amberCount(for: .appInformation) == 1)
        #expect(counts.amberCount(for: .storePage) == 0)
        #expect(counts.count(for: .subscriptionPricing) == 0)
        #expect(counts.total == 0)
        #expect(counts.accessibilityText(for: .subscriptionPricing) == "Pricing, 1 price test needs its old prices")
        let both = SectionBadgeCounts([.subscriptionPricing: 2], oldPricesMissing: 3)
        #expect(both.accessibilityText(for: .subscriptionPricing) == "Pricing, 2 suggestions to review, 3 price tests need their old prices")
        #expect(both.accessibilitySummary == both.accessibilityText(for: .subscriptionPricing))
    }

    @Test func repliesAndEventLanguagesCountTowardTheirSections() {
        let extras = SectionBadgeCounts.Extras(newFindings: 2, reviewReplies: 6, eventLanguages: 9)
        let counts = SectionBadgeCounts(appID: "1", suggestions: FieldSuggestionStore(), extras: extras)
        #expect(counts.count(for: .reviews) == 6)
        #expect(counts.count(for: .inAppEvents) == 9)
        #expect(counts.count(for: .analytics) == 2)
        // The app menu's purple total is suggestions only: not the gray findings.
        #expect(counts.total == 15)
    }

    @Test func eachSectionSaysItsOwnCount() {
        let counts = SectionBadgeCounts([.inAppEvents: 9, .reviews: 1], newFindings: 2)
        #expect(counts.accessibilityText(for: .inAppEvents) == "In-App Events, 9 suggestions to review")
        #expect(counts.accessibilityText(for: .reviews) == "Reviews, 1 suggestion to review")
        #expect(counts.accessibilityText(for: .analytics) == "Analytics, 2 new findings")
        #expect(counts.accessibilityText(for: .overview) == "Overview")
    }
}
