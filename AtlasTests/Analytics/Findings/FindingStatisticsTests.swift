//
//  FindingStatisticsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The findings' numbers: impressions that fell by source, territories by
/// downloads per impression, deletions per device-day, and how sure each
/// claim is.
@Suite("Analytics · what the findings measure")
struct FindingStatisticsTests {
    private typealias Data = AnalyticsTestData
    private typealias Rows = ReportsTestData

    // MARK: - Impressions by source

    /// 35 days of search and browse impressions: 50 a day each for four
    /// weeks (browse swinging between 5 and 95 when `browseNoise`), then
    /// `searchLastWeek` a day of search and `browseLastWeek` of browse.
    private func impressions(searchLastWeek: Int, browseLastWeek: Int = 50, browseNoise: Bool = false) -> AnalyticsDataset {
        var dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal")
        // The newest three days are still arriving: Apple's finished week ends
        // before them, and what they say changes nothing.
        for back in 0..<38 {
            let search = back < 3 ? 0 : back < 10 ? searchLastWeek : 50
            let browse = back < 3 ? 0 : back < 10 ? browseLastWeek : browseNoise ? (back.isMultiple(of: 2) ? 5 : 95) : 50
            dataset.engagement.append(Data.fact(back: back, source: "App Store Search", impressions: search, downloads: 2))
            dataset.engagement.append(Data.fact(back: back, source: "App Store Browse", impressions: browse, downloads: 1))
        }
        return dataset
    }

    @Test func searchImpressionsThatFellAreAFindingWithTheWeekAgainstBefore() throws {
        // 30 a day against 50: 210 against 350 a week.
        let findings = FindingRules.impressionFindings(impressions(searchLastWeek: 30), now: .now)
        let search = try #require(findings.first { $0.id == "impressions.App Store Search" })
        let day = AnalyticsText.day(Data.through.adding(-10).date)
        #expect(search.title == "Search impressions fell 40% after \(day)")
        #expect(search.why.hasPrefix("210 against 350 a week."))
        #expect(search.numbers.map(\.value) == ["210", "350", "−40%"])
        #expect(search.sureness == .sure)
        #expect(search.action == .storePage(locale: nil))
        #expect(search.secondAction == .changes)
        // Browse didn't fall.
        #expect(findings.count == 1)
    }

    @Test func aSmallFallOrANoisySourceIsNoFinding() {
        // 45 a day against 50: 10%, under the 20% worth saying.
        #expect(FindingRules.impressionFindings(impressions(searchLastWeek: 45), now: .now).isEmpty)
        // Browse swung between 5 and 95 a day: 30 a day is within that.
        let noisy = impressions(searchLastWeek: 50, browseLastWeek: 30, browseNoise: true)
        #expect(!FindingRules.impressionFindings(noisy, now: .now).contains { $0.id == "impressions.App Store Browse" })
    }

    @Test func impressionsNeedFiveWeeksOfDays() {
        var dataset = impressions(searchLastWeek: 10)
        dataset.engagement.removeAll { $0.day < Data.through.adding(-23) }
        #expect(FindingRules.impressionFindings(dataset, now: .now).isEmpty)
    }

    @Test func sourcesHaveShortNamesForATitle() {
        #expect(FindingRules.impressionSourceName("App Store Search") == "Search")
        #expect(FindingRules.impressionSourceName("Web Referrer") == "Web link")
        #expect(FindingRules.impressionSourceName("Institutional Purchase") == "Institutional Purchase")
    }

    // MARK: - Territories by downloads per impression

    @Test func aTerritoryFindingSaysDownloadsPerImpressionAgainstTheRestForTheSameSources() throws {
        var dataset = Data.lumen
        dataset.engagement = [
            Data.fact(territory: "US", impressions: 150_000, views: 8300, downloads: 2850),
            Data.fact(territory: "DE", impressions: 24800, views: 1480, downloads: 260),
            Data.fact(back: 60, impressions: 1),
        ]
        let context = AnalyticsContext(
            primaryLocale: StoreLocaleCatalog.locale(code: "en-US"),
            pageLocales: ["en-US", "de-DE"].compactMap(StoreLocaleCatalog.locale(code:)), machineTranslated: ["de-DE"]
        )
        let findings = FindingRules.territories(dataset, period: AnalyticsPeriod(ending: Data.through, length: 28), context: context, now: .now)
        let germany = try #require(findings.first)
        #expect(germany.id == "territory.downloads.DE")
        #expect(germany.numbers.first?.label == "Downloads per impression")
        #expect(germany.numbers.first?.value == AnalyticsText.percent(260.0 / 24800))
        #expect(germany.numbers.first?.note == "Lumen Journal elsewhere \(AnalyticsText.percent(0.019))")
        #expect(germany.sureness == .sure)
        #expect(findings.count == 1)
    }

    // MARK: - Deletions per device-day

    private func deletions(new: Int, old: Int) -> AnalyticsDataset {
        var sessions: [ReportFact] = []
        var crashes: [ReportFact] = []
        for back in 0..<20 {
            sessions.append(Rows.sessions(back, version: "1.3", sessions: 2000, devices: 600))
            sessions.append(Rows.sessions(back, version: "1.4", sessions: 2000, devices: 600))
            crashes.append(Rows.crashes(back, version: "1.3", count: 2))
            crashes.append(Rows.crashes(back, version: "1.4", count: 2))
        }
        let installs = [
            Rows.fact(0, ["Delete", "", "1.3", "iPhone", "App Store Search", "", "", "Product page", "", "", "US"], [old, old]),
            Rows.fact(0, ["Delete", "", "1.4", "iPhone", "App Store Search", "", "", "Product page", "", "", "US"], [new, new]),
        ]
        var dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen")
        dataset.reports = Rows.archive([.sessions: sessions, .crashes: crashes, .installs: installs])
        return dataset
    }

    @Test func deletionsAreCountedPerThousandDeviceDays() throws {
        let finding = try #require(FindingRules.reportFindings(deletions(new: 600, old: 60), now: .now).first { $0.id == "stability.deletions.1.4" })
        // 600 in 8,400 device-days: 600 devices on the 14 days compared.
        #expect(finding.numbers.first?.label == "Deletions per \(AnalyticsText.thousand) device-days · 1.4")
        #expect(finding.numbers.first?.value == AnalyticsText.perThousand(600.0 * 1000 / 8400))
        #expect(finding.why.contains("per \(AnalyticsText.thousand) device-days"))
        #expect(finding.surenessDetail.contains("\(AnalyticsText.count(8400)) device-days"))
        #expect(finding.sureness == .sure)
    }

    @Test func theDeviceDayTestIsWiderThanAPlainOne() {
        // 46 against 30: a plain Poisson test says higher (z 1.8); the same
        // devices every day make it chance (z 1.3).
        let plain = AnalyticsStatistics.compareCounts(46, exposure: 12000, previous: 30, previousExposure: 12000)
        #expect(plain.outcome.isHigher)
        #expect(!FindingRules.reportFindings(deletions(new: 46, old: 30), now: .now).contains { $0.id == "stability.deletions.1.4" })
        var numbers = AfterDownloadNumbers()
        numbers.deletions = 30
        numbers.deviceDays = 12000
        #expect(numbers.deletionsPerThousandDeviceDays == 2.5)
        #expect(AfterDownloadNumbers().deletionsPerThousandDeviceDays == nil)
        #expect(AfterDownloadNumbers.deviceDayDispersion > 1)
    }

    // MARK: - Sureness kept and read back

    @Test func anOldFindingWithAWordForSurenessStillReads() throws {
        let finding = AnalyticsFinding(
            id: "a", source: .builtIn, title: "t", why: "w", sureness: .fairlySure, surenessDetail: "", action: .retention,
            date: Date(timeIntervalSince1970: 1000)
        )
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(finding)) as? [String: Any])
        #expect(object["sureness"] as? Int == HowSure.fairlySure.rawValue)
        for (word, sureness) in [("Rough", HowSure.notVerySure), ("Fairly sure", .fairlySure), ("Sure", .sure), ("Grob", .notVerySure)] {
            object["sureness"] = word
            let data = try JSONSerialization.data(withJSONObject: object)
            #expect(try JSONDecoder().decode(AnalyticsFinding.self, from: data).sureness == sureness)
        }
        #expect(try JSONDecoder().decode(AnalyticsFinding.self, from: JSONEncoder().encode(finding)) == finding)
    }

    @Test func theAssistantReadsHowSureTheClaimIs() {
        #expect(AnalyticsMCPJSON.sureness(.sure) == "sure")
        #expect(AnalyticsMCPJSON.sureness(.fairlySure) == "fairlySure")
        #expect(AnalyticsMCPJSON.sureness(.notVerySure) == "notVerySure")
        // A tight rate about the same as the average: precise, not sure.
        let rate = AnalyticsStatistics.rate(count: 3120, total: 9870, average: 0.316)
        let json = AnalyticsMCPJSON.rate(rate)
        #expect(json["sureness"] == "notVerySure")
        #expect(json["precision"] == "sure")
        #expect(json["againstAverage"] == "same")
        let few = AnalyticsMCPJSON.rate(AnalyticsStatistics.rate(count: 0, total: 24))
        #expect(few["sureness"] == "notVerySure")
        #expect(few["below90"] != nil)
    }
}
