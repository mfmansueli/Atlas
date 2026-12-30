//
//  TwoPathReport+Text.swift
//  Atlas
//

import Foundation

/// The two-path funnel's words (board 95, every string's kind as the
/// handoff table gives it).
extension TwoPathReport {
    /// "Search: 1 in 58 impressions became a download".
    var title: String {
        guard let row = headlineRow, let source = row.source else {
            return String(localized: "No impressions: every download came from a link", comment: "kind:title · Analytics two paths")
        }
        switch row.cell {
        case let .measured(rate):
            let whole = AnalyticsText.count(TwoPathText.oneIn(rate.value) ?? 1)
            return String(localized: "\(source.name): 1 in \(whole) impressions became a download", comment: "kind:title · Analytics two paths")
        case let .bound(upper, _, _):
            let whole = TwoPathText.denominator(upper)
            return String(localized: "\(source.name): under 1 in \(whole) impressions became a download", comment: "kind:title · Analytics two paths")
        default:
            let (count, total) = (AnalyticsText.count(row.downloads), AnalyticsText.count(row.impressions))
            return String(localized: "\(source.name): \(count) of \(total) impressions became a download", comment: "kind:title · Analytics two paths")
        }
    }

    /// "9 of 28 downloads came straight from search or browse, without
    /// opening the page."
    var why: String {
        let (count, total) = (AnalyticsText.count(straight), AnalyticsText.count(downloads))
        return String(
            localized: "\(count) of \(total) downloads came straight from search or browse, without opening the page.",
            comment: "kind:why · Analytics two paths"
        )
    }

    /// "Search, 1 in 58 impressions became a download. 9 of 28 came
    /// straight from search results".
    var spoken: String {
        let (count, total) = (AnalyticsText.count(straight), AnalyticsText.count(downloads))
        let head = title.replacingOccurrences(of: ": ", with: ", ")
        return String(localized: "\(head). \(count) of \(total) came straight from search or browse", comment: "kind:accessibility-label · Analytics two paths")
    }

    /// "Search, Browse": the sources the impressions come from.
    var impressionsDetail: String {
        impressionSources.map(\.name).formatted(.list(type: .and, width: .narrow))
    }

    /// "· 10%": page views per impression, a plain fraction (some page
    /// views have no impression before them).
    var pageViewText: String? {
        guard impressions > 0 else { return nil }
        return "· \(TwoPathText.percent(Double(pageViews) / Double(impressions)))"
    }

    /// "19 from the page · 9 without it".
    var downloadsDetail: String {
        let (page, search) = (AnalyticsText.count(fromPage), AnalyticsText.count(straight))
        return String(localized: "\(page) from the page · \(search) without it", comment: "kind:hint · Analytics two paths downloads")
    }

    /// "Nov 25–27 still arriving".
    var arrivingText: String? {
        arriving.map { String(localized: "\($0.text) still arriving", comment: "kind:status · Analytics period line") }
    }

    /// Under the funnel.
    var note: String {
        var note = String(
            localized: "First-time downloads. Page views from App Referrer and Web Referrer have no impressions, so they start at “Opened the page”.",
            comment: "kind:footnote · Analytics two paths"
        )
        if !isComplete {
            note += " " + String(
                localized: "Some days were read before Atlas counted downloads straight from results; the next refresh reads them again.",
                comment: "kind:footnote · Analytics two paths"
            )
        }
        return note
    }

    /// By source's note.
    var sourcesNote: String? {
        arriving.map {
            String(
                localized: "\($0.text) are still arriving; Apple adds late downloads for up to 3 days.",
                comment: "kind:footnote · Analytics By source"
            )
        }
    }

    // MARK: - How these two numbers are made

    var detailsWhy: String {
        String(localized: "Apple counts a download as “from the page” when the page was opened first.", comment: "kind:why · Analytics two paths details")
    }

    var details: [TwoPathFact] {
        var facts: [TwoPathFact] = []
        if let search = row(.search), search.hasImpressions {
            let share = TwoPathText.percent(Double(search.straight) / Double(search.impressions))
            let (count, total) = (AnalyticsText.count(search.straight), AnalyticsText.count(search.impressions))
            facts.append(TwoPathFact(
                label: String(localized: "Straight from search", comment: "kind:label · Analytics two paths details"),
                value: String(
                    localized: "\(count) downloads tapped Get in the results: \(share) of \(total) search impressions",
                    comment: "kind:detail · Analytics two paths details"
                )
            ))
        }
        if pageViews > 0 {
            let share = TwoPathText.percent(Double(fromPage) / Double(pageViews))
            let (count, total) = (AnalyticsText.count(fromPage), AnalyticsText.count(pageViews))
            facts.append(TwoPathFact(
                label: String(localized: "From the page", comment: "kind:label · Analytics two paths details"),
                value: String(localized: "\(count) of \(total) page views: \(share)", comment: "kind:detail · Analytics two paths details")
            ))
        }
        facts.append(TwoPathFact(
            label: String(localized: "Source", comment: "kind:label · Analytics two paths details"),
            value: String(localized: "App Analytics, first-time downloads, \(period.text)", comment: "kind:detail · Analytics two paths details")
        ))
        if let arriving {
            facts.append(TwoPathFact(
                label: String(localized: "Late data", comment: "kind:label · Analytics two paths details"),
                value: String(localized: "\(arriving.text) can still grow by a few downloads", comment: "kind:detail · Analytics two paths details")
            ))
        }
        return facts
    }
}
