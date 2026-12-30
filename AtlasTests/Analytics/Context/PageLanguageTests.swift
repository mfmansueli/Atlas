//
//  PageLanguageTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · which page a country sees")
struct PageLanguageTests {
    private typealias Data = AnalyticsTestData

    private func context(_ codes: [String]) -> AnalyticsContext {
        AnalyticsContext(primaryLocale: StoreLocaleCatalog.locale(code: codes[0]), pageLocales: codes.compactMap(StoreLocaleCatalog.locale(code:)))
    }

    @Test func aCountryWhoseLanguageAppleDoesntOfferMissesNoPage() {
        let context = context(["en-US"])
        #expect(context.textState(for: "PH") == .written)
        #expect(context.missingLanguage(for: "PH") == nil)
    }

    @Test func aCountryWhoseLanguageTheAppDoesntHave() {
        let context = context(["en-US", "de-DE"])
        #expect(context.textState(for: "IN") == .noPage)
        #expect(context.missingLanguage(for: "IN") == "hi")
        #expect(context.textState(for: "DE") == .written)
        #expect(context.locale(for: "IN")?.code == "en-US")
    }

    @Test func aChangeInOneLanguageLeavesOutOnlyPlacesThatCanShowIt() {
        let context = context(["en-US", "de-DE", "ja"])
        let unchanged = context.territories(without: ["de-DE"], among: ["DE", "AT", "CH", "JP", "US"])
        #expect(unchanged.contains("JP"))
        #expect(!unchanged.contains("DE"))
        #expect(!unchanged.contains("AT"))
        #expect(!unchanged.contains("CH"))
        // Without the app's pages nothing is known.
        #expect(AnalyticsContext.empty.territories(without: ["de-DE"], among: ["JP"]).isEmpty)
    }

    /// Before the app's languages are read, and for a language that's no
    /// country's main one, a change is never measured in every country.
    @Test func aChangeIsMeasuredWhereItsLanguageShows() {
        let some = ["US", "KR", "ES", "CA", "FR", "DE"]
        #expect(context(["en-US", "ko"]).territories(changedBy: ["ko"], among: some) == ["KR"])
        #expect(AnalyticsContext.empty.territories(changedBy: ["ko"], among: some) == ["KR"])
        #expect(context(["en-US", "es-ES", "ca"]).territories(changedBy: ["ca"], among: some) == ["ES"])
        #expect(context(["en-US", "fr-FR", "fr-CA"]).territories(changedBy: ["fr-CA"], among: some) == ["CA"])
        // No language named: the change is everywhere.
        #expect(context(["en-US"]).territories(changedBy: [], among: some).isEmpty)
    }

    @Test func theFindingNamesTheCountryThatSawTheAppMost() throws {
        let dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal", engagement: [
            Data.fact(territory: "US", impressions: 5000), Data.fact(territory: "PH", impressions: 900), Data.fact(territory: "IN", impressions: 400),
            Data.fact(territory: "JP", impressions: 300),
        ])
        let period = AnalyticsPeriod(ending: Data.through, length: 28)
        let findings = FindingRules.missingLanguage(dataset, period: period, context: context(["en-US"]), now: Data.through.date)
        let finding = try #require(findings.first)
        #expect(findings.count == 1)
        #expect(finding.id == "language.IN.hi")
        #expect(finding.title == "India can read your page in Hindi")
        #expect(finding.why.contains("400"))
    }

    @Test func aHundredImpressionsAreNeeded() {
        let dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal", engagement: [Data.fact(territory: "IN", impressions: 99)])
        let period = AnalyticsPeriod(ending: Data.through, length: 28)
        #expect(FindingRules.missingLanguage(dataset, period: period, context: context(["en-US"]), now: Data.through.date).isEmpty)
    }
}
