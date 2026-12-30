//
//  DebugTwoPathData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Boards 95–96's numbers, Alba's real ones from Nov 6–27 drawn on the
/// sample app Fieldnote Scanner: 837 impressions, 84 page views, 28
/// first-time downloads, 9 of them straight from search results; Italy's
/// 88 search impressions open the page 26 times. "Today" is Nov 29.
enum DebugTwoPathData {
    typealias AppIDs = DebugFixtures.AppID

    static let today = SampleAnalyticsData.date(month: 11, day: 29)
    static let first = AnalyticsDay(SampleAnalyticsData.date(month: 11, day: 6))
    static let dayCount = 22

    /// Downloads from the page and straight from results, day by day
    /// (the board's chart).
    private static let pageByDay = [1, 0, 1, 1, 0, 2, 1, 0, 1, 1, 1, 0, 2, 1, 1, 0, 1, 1, 1, 1, 1, 1]
    private static let straightByDay = [0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 1, 0, 1]

    /// The 22 smaller countries of search: 107 impressions, 5 page views,
    /// 2 straight downloads between them.
    private static let smallCountries = [
        "ES", "NL", "SE", "CH", "AT", "BE", "PT", "PL", "IE", "DK", "NO", "FI", "CA", "AU", "NZ", "MX", "BR", "JP", "KR", "IN", "SG", "CZ",
    ]

    /// One territory and source over the 22 days.
    private struct Slice {
        let territory: String
        let source: String
        let impressions: Int
        let views: Int
        /// Downloads from the page, and straight from results.
        let page: Int
        let straight: Int

        init(_ territory: String, _ source: String, _ impressions: Int, _ views: Int, _ page: Int, _ straight: Int) {
            (self.territory, self.source, self.impressions, self.views, self.page, self.straight) =
                (territory, source, impressions, views, page, straight)
        }
    }

    private static var slices: [Slice] {
        var slices = [
            Slice("US", "App Store Search", 402, 13, 2, 4), Slice("DE", "App Store Search", 96, 4, 0, 1), Slice("GB", "App Store Search", 71, 3, 0, 1),
            Slice("FR", "App Store Search", 48, 2, 1, 0), Slice("IT", "App Store Search", 88, 26, 2, 1),
            Slice("US", "App Store Browse", 25, 4, 1, 0), Slice("US", "App Referrer", 0, 24, 11, 0), Slice("US", "Web Referrer", 0, 3, 2, 0),
        ]
        for (index, code) in smallCountries.enumerated() {
            slices.append(Slice(code, "App Store Search", index < 19 ? 5 : 4, index < 5 ? 1 : 0, 0, index < 2 ? 1 : 0))
        }
        return slices
    }

    /// The archive: impressions and page views spread over the 22 days,
    /// downloads on the days the board's chart puts them.
    static var albaArchive: EngagementArchive {
        var facts: [EngagementFact: EngagementFact] = [:]
        func add(_ day: Int, _ territory: String, _ source: String, change: (inout EngagementFact) -> Void) {
            let key = EngagementFact(day: first.adding(day), territory: territory, source: source, device: "iPhone")
            var fact = facts[key] ?? key
            change(&fact)
            facts[key] = fact
        }
        var pageQueue: [(String, String)] = []
        var straightQueue: [(String, String)] = []
        for (offset, slice) in slices.enumerated() {
            let (territory, source, impressions, views) = (slice.territory, slice.source, slice.impressions, slice.views)
            for day in 0..<dayCount {
                // The remainder goes to different days for each slice.
                let shift = (day + offset * 5) % dayCount
                let shown = impressions / dayCount + (shift < impressions % dayCount ? 1 : 0)
                let opened = views / dayCount + (shift < views % dayCount ? 1 : 0)
                if shown + opened > 0 {
                    add(day, territory, source) { fact in
                        fact.impressions += shown
                        fact.pageViews += opened
                    }
                }
            }
            pageQueue += Array(repeating: (territory, source), count: slice.page)
            straightQueue += Array(repeating: (territory, source), count: slice.straight)
        }
        for day in 0..<dayCount {
            for _ in 0..<pageByDay[day] where !pageQueue.isEmpty {
                let (territory, source) = pageQueue.removeFirst()
                add(day, territory, source) { $0.downloads += 1 }
            }
            for _ in 0..<straightByDay[day] where !straightQueue.isEmpty {
                let (territory, source) = straightQueue.removeFirst()
                add(day, territory, source) { fact in
                    fact.downloads += 1
                    fact.downloadsWithoutPage += 1
                    fact.getTapsFromResults += 1
                }
            }
        }
        return EngagementArchive(facts: EngagementFact.merged(Array(facts.values)))
    }

    /// A first week: 3 downloads, too few for rates.
    static var fewArchive: EngagementArchive {
        var facts: [EngagementFact] = []
        for day in 0..<6 {
            var fact = EngagementFact(day: first.adding(16 + day), territory: "US", source: "App Store Search", device: "iPhone")
            fact.impressions = 14
            fact.pageViews = day % 2
            fact.downloads = day < 3 ? 1 : 0
            fact.downloadsWithoutPage = day == 0 ? 1 : 0
            facts.append(fact)
        }
        return EngagementArchive(facts: facts)
    }

    /// Lumen with the downloads straight from results Apple's Downloads
    /// report would split out: about half of search's, a quarter of
    /// browse's.
    static var lumenArchive: EngagementArchive {
        let archive = SampleAnalyticsData.lumenArchive
        let facts = archive.facts.map { fact in
            var fact = fact
            let share = fact.source == "App Store Search" ? 0.53 : fact.source == "App Store Browse" ? 0.25 : 0
            fact.downloadsWithoutPage = Int((Double(fact.downloads) * share).rounded())
            fact.getTapsFromResults = fact.downloadsWithoutPage
            return fact
        }
        return EngagementArchive(facts: facts, pageFacts: archive.pageFacts)
    }

    /// Both of Alba's ratings, 5 ★ each, from Italy.
    static let italianRatings = TerritoryRatings(counts: ["IT": 2], averages: ["IT": 5])

    /// The sample store with Fieldnote holding Alba's numbers.
    @MainActor
    static func store(archive: EngagementArchive = albaArchive, leftOut: [String] = []) -> AnalyticsStore {
        let store = SampleAnalyticsData.store()
        store.now = { today }
        store.load(
            appID: AppIDs.fieldnote,
            record: AnalyticsAppRecord(askedOn: SampleAnalyticsData.date(month: 11, day: 4), lastChecked: today, announcedArrival: true),
            archive: archive
        )
        for code in leftOut {
            store.updateTraffic({ $0.leaveOut(code) }, for: AppIDs.fieldnote)
        }
        return store
    }
}
#endif
