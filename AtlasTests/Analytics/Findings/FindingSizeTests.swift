//
//  FindingSizeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// About how much a month a finding is about, and the order it gives.
@Suite("Analytics · how large a finding is")
struct FindingSizeTests {
    private typealias Data = AnalyticsTestData

    // MARK: - The size

    @Test func aSizeIsAMonths() {
        #expect(FindingSize(28, over: 28, unit: .downloads)?.amount == 30)
        #expect(FindingSize(7, over: 7, unit: .trials)?.amount == 30)
        // Under two a month there's nothing to size.
        #expect(FindingSize(1.99, over: 30, unit: .downloads) == nil)
        #expect(FindingSize(2, over: 30, unit: .downloads)?.rounded == 2)
        #expect(FindingSize(-40, over: 30, unit: .downloads) == nil)
        #expect(FindingSize(nil, over: 30, unit: .downloads) == nil)
        #expect(FindingSize(.infinity, over: 30, unit: .downloads) == nil)
        #expect(FindingSize(40, over: 0, unit: .downloads) == nil)
    }

    @Test func itReadsAsAnEstimate() {
        func rounded(_ amount: Double) -> Int? { FindingSize(amount, over: 30, unit: .downloads)?.rounded }
        #expect(rounded(47.4) == 47)
        #expect(rounded(99.4) == 99)
        #expect(rounded(104) == 100)
        #expect(rounded(456) == 460)
        #expect(rounded(1234) == 1200)
        #expect(rounded(99600) == 100_000)
        #expect(FindingSize(47, over: 30, unit: .downloads)?.text == "about 47 downloads")
        #expect(FindingSize(47, over: 30, unit: .trials)?.text == "about 47 trials")
        #expect(FindingSize(47, over: 30, unit: .paidPlans)?.text == "about 47 paid plans")
        #expect(FindingSize(47, over: 30, unit: .subscribers)?.text == "about 47 subscribers")
        #expect(FindingSize(47, over: 30, unit: .dollars)?.text == "about \(AnalyticsText.dollars(47))")
    }

    /// 1,000 downloads, 100 trials, 50 paid and $500: one trial is worth ten
    /// downloads, one paid plan twenty, one dollar two.
    @Test func sizesOfDifferentUnitsAreComparedInDownloads() throws {
        var totals = FunnelTotals()
        totals.downloads = 1000
        totals.trials = 100
        totals.paid = 50
        totals.proceeds = 500
        func downloads(_ unit: FindingSize.Unit) throws -> Double {
            try #require(FindingSize(30, over: 30, unit: unit)).downloads(at: totals)
        }
        #expect(try downloads(.downloads) == 30)
        #expect(try abs(downloads(.trials) - 300) < 0.001)
        #expect(try abs(downloads(.paidPlans) - 600) < 0.001)
        #expect(try abs(downloads(.subscribers) - 600) < 0.001)
        #expect(try abs(downloads(.dollars) - 60) < 0.001)
        // Without the app's own rates, as it is.
        #expect(FindingSize(30, over: 30, unit: .trials)?.downloads(at: FunnelTotals()) == 30)
    }

    // MARK: - The order

    private func finding(_ id: String, _ size: FindingSize? = nil) -> AnalyticsFinding {
        AnalyticsFinding(
            id: id, source: .builtIn, title: id, why: "", numbers: [FindingNumber(label: "Rate", value: "1%")], sureness: .sure, surenessDetail: "",
            action: .retention, size: size
        )
    }

    @Test func whatStopsOrBreaksComesFirstThenTheLargest() throws {
        var totals = FunnelTotals()
        totals.downloads = 1000
        totals.trials = 100
        let findings = FindingRules.ordered([
            finding("step.pageViews", FindingSize(200, over: 30, unit: .downloads)), finding("language.IN.hi"),
            finding("step.trials", FindingSize(30, over: 30, unit: .trials)), finding("keywords.room"),
            finding("territory.downloads.DE", FindingSize(40, over: 30, unit: .downloads)),
            finding("stability.crashes.1.4"), finding("zero.paid"),
        ], at: totals)
        // 30 trials are 300 downloads: more than 200.
        #expect(findings.map(\.id) == [
            "stability.crashes.1.4", "zero.paid", "step.trials", "step.pageViews", "territory.downloads.DE", "language.IN.hi", "keywords.room",
        ])
        let trials = try #require(findings.first { $0.id == "step.trials" })
        #expect(trials.numbers.map(\.value) == ["1%", "about 30 trials"])
        #expect(abs((trials.gain ?? 0) - 300) < 0.001)
        // Nothing when it can't be worked out.
        let language = try #require(findings.first { $0.id == "language.IN.hi" })
        #expect(language.numbers.count == 1)
        #expect(language.gain == nil)
    }

    // MARK: - From the rules

    /// 6.1% of impressions opened the page, now 5.6%: 900 page views, 31.8%
    /// of which download.
    @Test func aStepIsSizedAtItsEarlierRate() throws {
        var dataset = Data.lumen
        dataset.engagement = [
            Data.fact(impressions: 174_800, views: 9780, downloads: 3110), Data.fact(back: 28, impressions: 174_800, views: 10680, downloads: 3310),
            Data.fact(back: 60, impressions: 1),
        ]
        let step = try #require(FindingRules.findings(dataset, context: .empty).first { $0.id == "step.pageViews" })
        #expect(step.size?.unit == .downloads)
        #expect(abs((step.size?.amount ?? 0) - 900 * 3110.0 / 9780 * 30 / 28) < 0.01)
        #expect(step.numbers.last == FindingNumber(label: "At stake, a month", value: "about 310 downloads"))
    }

    @Test func trialsThatStoppedAreSizedInTrials() throws {
        var dataset = Data.lumen
        dataset.engagement = [
            Data.fact(impressions: 100_000, views: 6000, downloads: 2000), Data.fact(back: 28, impressions: 100_000, views: 6000, downloads: 2000),
            Data.fact(back: 60, impressions: 1),
        ]
        dataset.events = [Data.event(.trialStart, 100), Data.event(.trialStart, 240, back: 28)]
        let step = try #require(FindingRules.findings(dataset, context: .empty).first { $0.id == "step.trials" })
        #expect(step.size?.unit == .trials)
        #expect(abs((step.size?.amount ?? 0) - 150) < 0.001)
        #expect(step.numbers.last?.value == "about 150 trials")
    }

    /// 350 impressions a week, now 210, at 4% downloading before.
    @Test func impressionsThatFellAreSizedByWhatTheyBrought() throws {
        var dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal")
        for back in 0..<38 {
            dataset.engagement.append(Data.fact(back: back, impressions: back < 10 ? 30 : 50, downloads: back < 10 ? 1 : 2))
        }
        let search = try #require(FindingRules.impressionFindings(dataset, now: .now).first)
        #expect(search.size == FindingSize(140 * 0.04, over: 7, unit: .downloads))
        #expect(search.size?.text == "about 24 downloads")
        // No downloads to speak of before: no size.
        for index in dataset.engagement.indices { dataset.engagement[index].downloads = 0 }
        #expect(FindingRules.impressionFindings(dataset, now: .now).first?.size == nil)
    }

    // MARK: - Saved

    @Test func aFindingSavedBeforeSizesStillReads() throws {
        let sized = finding("a", FindingSize(40, over: 30, unit: .trials))
        #expect(try JSONDecoder().decode(AnalyticsFinding.self, from: JSONEncoder().encode(sized)) == sized)
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(sized)) as? [String: Any])
        object["size"] = nil
        let old = try JSONDecoder().decode(AnalyticsFinding.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(old.size == nil)
        #expect(old.id == "a")
    }
}
