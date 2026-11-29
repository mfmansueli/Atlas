//
//  TwoPathSourceRow.swift
//  Atlas
//

import Foundation

/// One line of By source (board 95): a source's counts, its downloads
/// split into straight from results and from the page, and its downloads
/// per impression against itself in the period before.
struct TwoPathSourceRow: Hashable, Sendable, Identifiable {
    /// nil for "All sources".
    var source: TwoPathSource?
    var impressions = 0
    var pageViews = 0
    var downloads = 0
    /// First-time downloads with no page before them.
    var straight = 0
    var cell = TwoPathRateCell.none
    /// Downloads per impression against the period before; nil without one
    /// or when it could be chance.
    var verdict: Verdict?
    var verdictSureness: HowSure?

    var id: String { source?.key ?? "total" }
    var isTotal: Bool { source == nil }
    var fromPage: Int { max(0, downloads - straight) }
    var hasImpressions: Bool { impressions > 0 }

    var name: String {
        source?.name ?? String(localized: "All sources", comment: "kind:label · Analytics By source total")
    }

    /// "9 straight · 5 from page", when some came straight from results.
    var downloadsDetail: String? {
        guard straight > 0, source != nil else { return nil }
        return String(
            localized: "\(AnalyticsText.count(straight)) straight · \(AnalyticsText.count(fromPage)) from page",
            comment: "kind:hint · Analytics By source downloads"
        )
    }

    /// "Search: impressions 812, page views 53, downloads 14, 1.7% · 1 in
    /// 58" for VoiceOver.
    var spoken: String {
        let shown = hasImpressions ? AnalyticsText.count(impressions) : "—"
        let (views, got) = (AnalyticsText.count(pageViews), AnalyticsText.count(downloads))
        let rate = [cell.text, cell.hint].compactMap(\.self).joined(separator: ", ")
        return String(
            localized: "\(name): impressions \(shown), page views \(views), downloads \(got), \(rate)",
            comment: "kind:accessibility-label · Analytics By source row"
        )
    }
}
