//
//  TwoPathReport.swift
//  Atlas
//

import Foundation

/// Analytics → Overview's two paths to a download (README-DS §18.1, board
/// 95): impressions, then either the page or Get straight in the search
/// results, then downloads, with By source and the downloads per day.
/// Downloads per impression is the headline, source by source, because
/// many small apps' downloads never open the page.
struct TwoPathReport: Hashable, Sendable {
    /// Under this many downloads in the period, rates say nothing yet:
    /// "Too few to show rates".
    static let minimumDownloads = 20

    var appName: String
    var period: AnalyticsPeriod
    /// The newest days of the period, whose numbers can still rise.
    var arriving: AnalyticsPeriod?
    var impressions = 0
    var pageViews = 0
    var downloads = 0
    /// First-time downloads with no page before them.
    var straight = 0
    /// One per source that has something, Search first.
    var rows: [TwoPathSourceRow] = []
    var total = TwoPathSourceRow()
    var days: [TwoPathDay] = []
    /// False when some days were read before Atlas kept the downloads
    /// without a page: their straight count reads as zero.
    var isComplete = true
    /// The same days counted as the funnel counts them: the shares shown
    /// here are its rates.
    var totals = FunnelTotals()

    var fromPage: Int { max(0, downloads - straight) }
    var isTooFew: Bool { downloads < Self.minimumDownloads }

    /// The sources with impressions: "Search, Browse".
    var impressionSources: [TwoPathSource] {
        rows.filter(\.hasImpressions).compactMap(\.source)
    }

    /// The row the title quotes: Search when it has impressions, else the
    /// source with the most.
    var headlineRow: TwoPathSourceRow? {
        if let search = rows.first(where: { $0.source == .search && $0.hasImpressions }) { return search }
        return rows.filter(\.hasImpressions).max { $0.impressions < $1.impressions }
    }

    func row(_ source: TwoPathSource) -> TwoPathSourceRow? {
        rows.first { $0.source == source }
    }

    /// The share of the split bar that came from the page, 0…1.
    var pageShare: Double {
        downloads > 0 ? Double(fromPage) / Double(downloads) : 0
    }
}
