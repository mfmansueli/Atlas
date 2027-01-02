//
//  FallOriginTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The one source and country most of a fall is in, named only when the
/// rest held.
@Suite("Analytics · where a fall is")
struct FallOriginTests {
    private typealias Data = AnalyticsTestData

    private func part(_ territory: String, now: (Int, Int), before: (Int, Int), source: String = "App Store Search") -> RatePart<SourceInCountry> {
        RatePart(
            key: SourceInCountry(source: source, territory: territory), count: now.0, total: now.1, previousCount: before.0, previousTotal: before.1
        )
    }

    // MARK: - A rate

    /// Germany halves; the United States and France lose `slip` each, too
    /// little to be real.
    private func origin(slip: Int) -> FallOrigin? {
        .ofRate([
            part("DE", now: (100, 5000), before: (200, 5000)),
            part("US", now: (4000 - slip, 100_000), before: (4000, 100_000)),
            part("FR", now: (4000 - slip, 100_000), before: (4000, 100_000)),
        ])
    }

    @Test func itHasToExplainHalfOfTheFall() throws {
        // 100 of 198 people, then 100 of 220.
        let germany = try #require(origin(slip: 49))
        #expect(germany.place == SourceInCountry(source: "App Store Search", territory: "DE"))
        #expect(germany.before == 0.04)
        #expect(germany.now == 0.02)
        #expect(origin(slip: 60) == nil)
    }

    @Test func aFallThatsTheSameEverywhereHasNoOrigin() {
        #expect(FallOrigin.ofRate([
            part("US", now: (3000, 100_000), before: (6000, 100_000)), part("DE", now: (600, 20000), before: (1200, 20000)),
        ]) == nil)
    }

    @Test func aFallThatCouldBeChanceHasNoOrigin() {
        #expect(FallOrigin.ofRate([
            part("US", now: (6000, 100_000), before: (6000, 100_000)), part("DE", now: (18, 1000), before: (20, 1000)),
        ]) == nil)
        #expect(FallOrigin.ofRate([]) == nil)
    }

    /// With nobody else to compare with, one country isn't "most of it".
    @Test func theRestNeedsEnoughPeople() {
        func origin(rest: Int) -> FallOrigin? {
            .ofRate([part("DE", now: (100, 5000), before: (200, 5000)), part("FR", now: (rest / 10, rest), before: (rest / 10, rest))])
        }
        #expect(origin(rest: 90) == nil)
        #expect(origin(rest: 100)?.place.territory == "DE")
    }

    /// Apple leaves the country out of some rows: there's no page to name.
    @Test func aCountryAppleDidntSayIsNoOrigin() {
        #expect(FallOrigin.ofRate([
            part("", now: (100, 5000), before: (200, 5000)), part("US", now: (4000, 100_000), before: (4000, 100_000)),
        ]) == nil)
    }

    @Test func theFindingNamesItAndItsPage() throws {
        var dataset = Data.lumen
        dataset.engagement = [
            Data.fact(territory: "US", impressions: 100_000, views: 6000, downloads: 2000),
            Data.fact(territory: "DE", impressions: 20000, views: 600, downloads: 200),
            Data.fact(back: 28, territory: "US", impressions: 100_000, views: 6000, downloads: 2000),
            Data.fact(back: 28, territory: "DE", impressions: 20000, views: 1200, downloads: 400),
            Data.fact(back: 60, impressions: 1),
        ]
        let step = try #require(FindingRules.findings(dataset, context: pages).first { $0.id == "step.pageViews" })
        let rates = "\(AnalyticsText.percent(0.06)) → \(AnalyticsText.percent(0.03))"
        #expect(step.why == "Most of it is Search in Germany: \(rates). Start with that country’s page.")
        #expect(step.why.count <= 110)
        #expect(step.action == .screenshots(locale: "de-DE"))
        let number = try #require(step.numbers.first { $0.label == "Search in Germany" })
        #expect(number.value == AnalyticsText.percent(0.03))
        #expect(number.note == "\(AnalyticsText.percent(0.06)) before")
    }

    /// Every country fell alike: the words stay about the step.
    @Test func withoutAnOriginTheFindingSaysWhatDecidesTheStep() throws {
        var dataset = Data.lumen
        dataset.engagement = [
            Data.fact(territory: "US", impressions: 100_000, views: 4000, downloads: 2000),
            Data.fact(territory: "DE", impressions: 50000, views: 2000, downloads: 1000),
            Data.fact(back: 28, territory: "US", impressions: 100_000, views: 6000, downloads: 2000),
            Data.fact(back: 28, territory: "DE", impressions: 50000, views: 3000, downloads: 1000),
            Data.fact(back: 60, impressions: 1),
        ]
        let step = try #require(FindingRules.findings(dataset, context: pages).first { $0.id == "step.pageViews" })
        #expect(step.why.hasPrefix("Search and browse show the icon"))
        #expect(step.action == .screenshots(locale: nil))
        #expect(!step.numbers.contains { $0.label.contains(" in ") })
    }

    // MARK: - Impressions

    private var pages: AnalyticsContext {
        AnalyticsContext(
            primaryLocale: StoreLocaleCatalog.locale(code: "en-US"), pageLocales: ["en-US", "de-DE"].compactMap(StoreLocaleCatalog.locale(code:))
        )
    }

    /// Impressions a day in each country, for four weeks and then from the
    /// newest complete week on.
    private func search(_ daily: [String: (before: Int, now: Int)]) -> AnalyticsFinding? {
        var dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal")
        for back in 0..<38 {
            for (territory, count) in daily.sorted(by: { $0.key < $1.key }) {
                dataset.engagement.append(Data.fact(back: back, territory: territory, impressions: back < 10 ? count.now : count.before))
            }
        }
        return FindingRules.impressionFindings(dataset, context: pages, now: .now).first
    }

    @Test func impressionsThatFellInOneCountrySayWhich() throws {
        let finding = try #require(search(["US": (100, 100), "DE": (50, 10)]))
        #expect(finding.why == "Most of it is in Germany: 70 against 350 a week. Search ranks the name, subtitle and keywords.")
        #expect(finding.why.count <= 110)
        #expect(finding.numbers.last == FindingNumber(label: "Germany, a week", value: "70", note: "350 before"))
        #expect(finding.action == .storePage(locale: "de-DE"))
    }

    @Test func impressionsThatFellEverywhereNameNoCountry() throws {
        let finding = try #require(search(["US": (100, 70), "DE": (50, 35)]))
        #expect(finding.numbers.count == 3)
        #expect(finding.why.hasPrefix("735 against"))
        #expect(finding.action == .storePage(locale: nil))
    }

    @Test func theOtherCountriesNeedFiftyImpressionsAWeek() throws {
        // 49 a week, then 56.
        #expect(try #require(search(["DE": (50, 10), "IN": (7, 7)])).numbers.count == 3)
        #expect(try #require(search(["DE": (50, 10), "IN": (8, 8)])).numbers.last?.label == "Germany, a week")
    }
}
