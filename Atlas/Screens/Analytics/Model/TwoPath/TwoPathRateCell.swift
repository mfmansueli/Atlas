//
//  TwoPathRateCell.swift
//  Atlas
//

import Foundation

/// The "Downloads per impression" cell of By source (board 95): a rate,
/// a bound with Too few, "No impressions" with the page-view fraction, or
/// "Not a rate" for the total. A source without impressions never gets a
/// broken rate.
enum TwoPathRateCell: Hashable, Sendable {
    /// "1.7% · 1 in 58".
    case measured(MeasuredRate)
    /// Under 3 downloads: "Under 1 in 5", Too few.
    case bound(upper: Double, count: Int, total: Int)
    /// Too few for a rate and no bound worth saying: "2 of 20", Too few.
    case tooFew(count: Int, total: Int)
    /// More downloads than impressions: not a share.
    case moreThanImpressions(count: Int, total: Int)
    /// App Referrer, Web Referrer: they start at the page. `pageDownloads`
    /// are the downloads that opened it first; nil when some days don't say.
    case noImpressions(pageDownloads: Int?, pageViews: Int)
    /// The total mixes sources with and without impressions.
    case notARate(sourcesWithout: Int)
    /// Nothing in the period.
    case none

    static func make(downloads: Int, impressions: Int, pageViews: Int, pageDownloads: Int?) -> TwoPathRateCell {
        guard impressions > 0 else {
            return pageViews > 0 || downloads > 0 ? .noImpressions(pageDownloads: pageDownloads, pageViews: pageViews) : .none
        }
        let rate = AnalyticsStatistics.rate(count: downloads, total: impressions)
        switch rate {
        case let .measured(measured): return .measured(measured)
        case let .moreThanTotal(count, total): return .moreThanImpressions(count: count, total: total)
        case let .tooFew(count, total):
            if let bound = rate.upperBound { return .bound(upper: bound, count: count, total: total) }
            return .tooFew(count: count, total: total)
        case .missing: return .none
        }
    }

    /// What the cell says, in Headline.
    var text: String {
        switch self {
        case let .measured(rate): TwoPathText.rate(rate.value)
        case let .bound(upper, _, _): TwoPathText.under(upper)
        case let .tooFew(count, total):
            String(localized: "\(AnalyticsText.count(count)) of \(AnalyticsText.count(total))", comment: "kind:label · a count of a total")
        case let .moreThanImpressions(count, total): AnalyticsText.times(Double(count) / Double(max(total, 1)))
        case .noImpressions: String(localized: "No impressions", comment: "kind:label · Analytics By source")
        case .notARate, .none: "—"
        }
    }

    /// The line under it.
    var hint: String? {
        switch self {
        case .measured, .moreThanImpressions, .none:
            nil
        case let .bound(_, count, total), let .tooFew(count, total):
            String(
                localized: "Too few to say more: \(AnalyticsText.count(count)) of \(AnalyticsText.count(total))",
                comment: "kind:hint · Analytics By source, a bound"
            )
        case let .noImpressions(pageDownloads, pageViews):
            pageDownloads.flatMap { Self.pageViewHint(downloads: $0, pageViews: pageViews) }
        case let .notARate(count) where count == 1:
            String(localized: "Not a rate: 1 source has no impressions", comment: "kind:hint · Analytics By source total")
        case let .notARate(count):
            String(localized: "Not a rate: \(count) sources have no impressions", comment: "kind:hint · Analytics By source total")
        }
    }

    /// "30% of page views downloaded", "11 of 24 page views downloaded" or
    /// "Too few: 2 of 3 page views". `downloads` are the ones that opened
    /// the page first.
    static func pageViewHint(downloads: Int, pageViews: Int) -> String? {
        guard pageViews > 0 else { return nil }
        switch AnalyticsStatistics.rate(count: downloads, total: pageViews) {
        case let .measured(rate):
            return String(
                localized: "\(TwoPathText.percent(rate.value)) of page views downloaded", comment: "kind:hint · Analytics By source, no impressions"
            )
        case let .tooFew(count, total) where count >= AnalyticsStatistics.minimumCount:
            return String(
                localized: "\(AnalyticsText.count(count)) of \(AnalyticsText.count(total)) page views downloaded",
                comment: "kind:hint · Analytics By source, no impressions"
            )
        default:
            return String(
                localized: "Too few: \(AnalyticsText.count(downloads)) of \(AnalyticsText.count(pageViews)) page views",
                comment: "kind:hint · Analytics By source, no impressions"
            )
        }
    }

    /// Too few to say more: the neutral Too few pill shows.
    var isTooFew: Bool {
        switch self {
        case .bound, .tooFew: true
        default: false
        }
    }

    /// The cell is a quiet label (label2), not a number.
    var isQuiet: Bool {
        switch self {
        case .noImpressions, .notARate, .none: true
        default: false
        }
    }
}
