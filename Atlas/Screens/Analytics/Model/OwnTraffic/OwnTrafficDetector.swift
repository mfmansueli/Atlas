//
//  OwnTrafficDetector.swift
//  Atlas
//

import Foundation

/// "Is this you?" (board 96): finds a territory whose search traffic is
/// probably the developer's own or a tester's. Conservative on purpose,
/// since the answer changes every total Atlas makes:
///
/// 1. The territory has at least `minimumImpressions` search impressions
///    and `minimumPageViews` page views from them, and everywhere else
///    `minimumRestImpressions` and `minimumRestPageViews`.
/// 2. Its search page-view rate is at least `minimumRatio` times
///    everywhere else's, and the two 90% ranges don't overlap.
/// 3. At least one other sign points the same way: this Mac's region is
///    the territory, most of the app's ratings come from it, or its page
///    views download at a quarter of everywhere else's rate or less
///    (downloads that opened the page, as the funnel counts them; no sign
///    either way while some days don't say which did).
///
/// Territories already answered (left out, or called real) aren't asked
/// about again. The strongest one wins; one card at a time.
enum OwnTrafficDetector {
    static let minimumImpressions = 40
    static let minimumPageViews = 5
    static let minimumRestImpressions = 100
    static let minimumRestPageViews = 3
    static let minimumRatio = 5.0
    /// Downloads per page view at this share of the rest's or less.
    static let fewDownloadsShare = 0.25

    /// The search source, as the parser spells it.
    static let searchSource = "App Store Search"

    static func suspect(
        _ dataset: AnalyticsDataset, period: AnalyticsPeriod, region: String?, ratings: TerritoryRatings, skip: Set<String>
    ) -> OwnTrafficSuspect? {
        var byTerritory: [String: (impressions: Int, pageViews: Int, downloads: Int)] = [:]
        for fact in dataset.engagement where fact.source == searchSource && period.contains(fact.day) && !fact.territory.isEmpty {
            var counts = byTerritory[fact.territory] ?? (0, 0, 0)
            counts.impressions += fact.impressions
            counts.pageViews += fact.pageViews
            counts.downloads += fact.pageDownloads
            byTerritory[fact.territory] = counts
        }
        let all = byTerritory.values.reduce((impressions: 0, pageViews: 0, downloads: 0)) {
            ($0.impressions + $1.impressions, $0.pageViews + $1.pageViews, $0.downloads + $1.downloads)
        }
        let candidates = byTerritory.compactMap { code, counts -> OwnTrafficSuspect? in
            guard !skip.contains(code) else { return nil }
            var suspect = OwnTrafficSuspect(
                territory: code, impressions: counts.impressions, pageViews: counts.pageViews, downloads: counts.downloads,
                restImpressions: all.impressions - counts.impressions, restPageViews: all.pageViews - counts.pageViews,
                restDownloads: all.downloads - counts.downloads
            )
            guard standsOut(suspect) else { return nil }
            suspect.regionMatches = region?.uppercased() == code
            suspect.ratingsFromIt = ratings.count(in: code)
            suspect.ratingsTotal = ratings.total
            suspect.ratingsAverage = ratings.average(in: code)
            suspect.fewDownloads = dataset.hasInputs(in: period) && hasFewDownloads(suspect)
            return suspect.supportCount > 0 ? suspect : nil
        }
        return candidates.max { ($0.ratio, $1.territory) < ($1.ratio, $0.territory) }
    }

    /// Rules 1 and 2: enough numbers, many times the rest, and surely so.
    static func standsOut(_ suspect: OwnTrafficSuspect) -> Bool {
        guard suspect.impressions >= minimumImpressions, suspect.pageViews >= minimumPageViews,
              suspect.restImpressions >= minimumRestImpressions, suspect.restPageViews >= minimumRestPageViews,
              suspect.ratio >= minimumRatio
        else { return false }
        let own = AnalyticsStatistics.wilson(count: suspect.pageViews, total: suspect.impressions)
        let rest = AnalyticsStatistics.wilson(count: suspect.restPageViews, total: suspect.restImpressions)
        return own.low > rest.high
    }

    /// The territory's page views download at a quarter of the rest's
    /// rate or less.
    static func hasFewDownloads(_ suspect: OwnTrafficSuspect) -> Bool {
        guard suspect.pageViews > 0, suspect.restPageViews > 0, suspect.restDownloads > 0 else { return false }
        let own = Double(suspect.downloads) / Double(suspect.pageViews)
        let rest = Double(suspect.restDownloads) / Double(suspect.restPageViews)
        return own <= rest * fewDownloadsShare
    }
}
