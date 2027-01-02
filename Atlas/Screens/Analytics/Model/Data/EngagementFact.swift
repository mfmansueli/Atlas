//
//  EngagementFact.swift
//  Atlas
//

import Foundation

/// One day's App Store numbers for one territory, source, device and
/// product page, added up from Apple's Discovery and Engagement and
/// Downloads reports.
struct EngagementFact: Hashable, Sendable, Codable {
    var day: AnalyticsDay
    /// ISO alpha-2, e.g. "DE"; "" when Apple didn't say.
    var territory: String
    /// Apple's Source Type, e.g. "App Store search".
    var source: String
    /// Apple's Device, e.g. "iPhone".
    var device: String
    /// The product page's name, from the Detailed reports only; "" in the
    /// Standard ones.
    var page: String = ""
    /// The app or website that sent people (Apple's Source Info), from the
    /// Detailed reports only; nil when Apple didn't say.
    var referrer: String?
    /// The campaign token (`ct`) of an App Analytics campaign link, from
    /// the Detailed reports only; nil without one.
    var campaign: String?
    /// Times the app showed in search, browse or a link preview.
    var impressions = 0
    var pageViews = 0
    /// First-time downloads.
    var downloads = 0
    var redownloads = 0
    /// The first-time downloads with no page before them (the Downloads
    /// report's "No page"): mostly straight from search or browse results.
    var downloadsWithoutPage = 0
    /// Taps on Get straight from search or browse results, without
    /// opening the page (Apple's Tap · Get on "No page"). Taps, not
    /// finished downloads: the Downloads report counts those.
    var getTapsFromResults = 0
    /// Taps on Get on the product page or the sheet other apps show.
    var getTapsOnPage = 0
    /// Screenshots or previews opened full screen (Apple's "Media view").
    var mediaViews = 0
    /// Apple's Unique Counts beside the impressions and page views: people
    /// rather than times. Kept and given to the assistant; rates still use
    /// the counts.
    var uniqueImpressions = 0
    var uniquePageViews = 0

    fileprivate enum CodingKeys: String, CodingKey {
        case day = "d", territory = "t", source = "s", device = "v", page = "p", referrer = "f", campaign = "c"
        case impressions = "i", pageViews = "w", downloads = "n", redownloads = "r", downloadsWithoutPage = "nr"
        case getTapsFromResults = "g", getTapsOnPage = "o", mediaViews = "m", uniqueImpressions = "ui", uniquePageViews = "uw"
    }

    /// Everything but the counts: facts with the same key add up.
    var key: EngagementFact {
        EngagementFact(day: day, territory: territory, source: source, device: device, page: page, referrer: referrer, campaign: campaign)
    }

    mutating func add(_ other: EngagementFact) {
        impressions += other.impressions
        pageViews += other.pageViews
        downloads += other.downloads
        redownloads += other.redownloads
        downloadsWithoutPage += other.downloadsWithoutPage
        getTapsFromResults += other.getTapsFromResults
        getTapsOnPage += other.getTapsOnPage
        mediaViews += other.mediaViews
        uniqueImpressions += other.uniqueImpressions
        uniquePageViews += other.uniquePageViews
    }

    /// Whether people from this source saw the app in the App Store before
    /// its page. Links open the page: Apple gives them no impressions.
    var isSeenFirst: Bool {
        !["App Referrer", "Web Referrer", "Institutional", "App Clip", "Unavailable"].contains(source)
    }

    /// The page views with an impression before them: none from a link.
    var seenPageViews: Int { isSeenFirst ? pageViews : 0 }
    /// The first-time downloads straight from the results, never more than
    /// the downloads.
    var straightDownloads: Int { min(downloadsWithoutPage, downloads) }
    /// The first-time downloads that opened the page first.
    var pageDownloads: Int { downloads - straightDownloads }

    /// Whether any count is above zero; a fact without one isn't kept.
    var hasCounts: Bool {
        impressions + pageViews + downloads + redownloads + getTapsFromResults + getTapsOnPage + mediaViews > 0
    }

    /// Facts with the same key merged into one, in a stable order.
    static func merged(_ facts: [EngagementFact]) -> [EngagementFact] {
        var byKey: [EngagementFact: EngagementFact] = [:]
        for fact in facts {
            byKey[fact.key, default: fact.key].add(fact)
        }
        return byKey.values.sorted {
            if ($0.day, $0.territory, $0.source, $0.device, $0.page) != ($1.day, $1.territory, $1.source, $1.device, $1.page) {
                return ($0.day, $0.territory, $0.source, $0.device, $0.page) < ($1.day, $1.territory, $1.source, $1.device, $1.page)
            }
            return ($0.referrer ?? "", $0.campaign ?? "") < ($1.referrer ?? "", $1.campaign ?? "")
        }
    }
}

// Facts saved before the taps, media views and unique counts were read
// have none of those keys: they decode as zero.
extension EngagementFact {
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        day = try container.decode(AnalyticsDay.self, forKey: .day)
        territory = try container.decode(String.self, forKey: .territory)
        source = try container.decode(String.self, forKey: .source)
        device = try container.decode(String.self, forKey: .device)
        page = try container.decodeIfPresent(String.self, forKey: .page) ?? ""
        referrer = try container.decodeIfPresent(String.self, forKey: .referrer)
        campaign = try container.decodeIfPresent(String.self, forKey: .campaign)
        impressions = try container.decodeIfPresent(Int.self, forKey: .impressions) ?? 0
        pageViews = try container.decodeIfPresent(Int.self, forKey: .pageViews) ?? 0
        downloads = try container.decodeIfPresent(Int.self, forKey: .downloads) ?? 0
        redownloads = try container.decodeIfPresent(Int.self, forKey: .redownloads) ?? 0
        downloadsWithoutPage = try container.decodeIfPresent(Int.self, forKey: .downloadsWithoutPage) ?? 0
        getTapsFromResults = try container.decodeIfPresent(Int.self, forKey: .getTapsFromResults) ?? 0
        getTapsOnPage = try container.decodeIfPresent(Int.self, forKey: .getTapsOnPage) ?? 0
        mediaViews = try container.decodeIfPresent(Int.self, forKey: .mediaViews) ?? 0
        uniqueImpressions = try container.decodeIfPresent(Int.self, forKey: .uniqueImpressions) ?? 0
        uniquePageViews = try container.decodeIfPresent(Int.self, forKey: .uniquePageViews) ?? 0
    }
}
