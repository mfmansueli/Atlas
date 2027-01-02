//
//  FunnelTotals.swift
//  Atlas
//

import Foundation

/// The funnel's counts over some days, for everything or one slice. A nil
/// count is one Apple didn't give.
struct FunnelTotals: Hashable, Sendable {
    var impressions: Int?
    var pageViews: Int?
    var downloads: Int?
    /// The page views and downloads of people who saw the app in search or
    /// browse first: what a rate of impressions counts. nil when unknown.
    var seenPageViews: Int?
    var seenDownloads: Int?
    var trials: Int?
    /// Paid starts: trials that converted, direct purchases, and offers
    /// (codes, promotional, win-back) that became the standard price.
    var paid: Int?
    /// Subscription starts: trials and offers begun, plus direct purchases.
    var starts: Int?
    /// After Apple's commission and taxes, in US dollars.
    var proceeds: Decimal?
    /// Trials that became paid…
    var paidFromTrial: Int?
    /// …of the trials that ended (paid, or canceled before any paid
    /// period): Subscriptions' trial → paid, the funnel's "Paid per trial".
    var trialsEnded: Int?
    /// Paid without a trial: counted in `paid`, never in "Paid per trial".
    var directPurchases: Int?
    /// Paid after an offer that isn't introductory: counted in `paid`,
    /// never in "Paid per trial".
    var paidFromOffers: Int?
    /// Charges behind `proceeds`: the count a change in proceeds is
    /// tested with.
    var charges: Int?
    /// Get taps, downloads without a page, media views and unique counts;
    /// nil without store-page data.
    var inputs: EngagementInputs?

    /// The downloads that opened the page first: what downloads per page
    /// view counts. Get in the search results skips the page. nil when
    /// unknown: some days were read before Atlas counted those.
    var pageDownloads: Int? {
        guard let downloads, let inputs, inputs.isComplete else { return nil }
        return max(0, downloads - inputs.downloadsWithoutPage)
    }

    /// There are downloads, but not which of them opened the page.
    var lacksPageDownloads: Bool { downloads != nil && pageDownloads == nil }

    func count(_ stage: FunnelStage) -> Int? {
        switch stage {
        case .impressions: impressions
        case .pageViews: pageViews
        case .downloads: downloads
        case .trials: trials
        case .paid: paid
        }
    }

    /// What a step's rate counts: the step itself, but only page views with
    /// an impression before them for Page views, only downloads that opened
    /// the page first for Downloads, and only trials that converted for
    /// Paid. Every view, finding and tool divides this, never the counts.
    func rateCount(_ stage: FunnelStage) -> Int? {
        switch stage {
        case .paid: paidFromTrial
        // Every page view came from a link: there's nothing to divide by.
        case .pageViews: impressions == 0 && linkPageViews > 0 ? nil : seenPageViews ?? pageViews
        case .downloads: pageDownloads
        case .impressions, .trials: count(stage)
        }
    }

    /// Downloads and page views that started from a link.
    var linkDownloads: Int { max(0, (downloads ?? 0) - (seenDownloads ?? downloads ?? 0)) }
    var linkPageViews: Int { max(0, (pageViews ?? 0) - (seenPageViews ?? pageViews ?? 0)) }

    /// What a step's rate divides by: the step before, but the trials that
    /// ended for Paid (one definition with Subscriptions' trial → paid).
    func rateTotal(_ stage: FunnelStage) -> Int? {
        if stage == .paid { return trialsEnded }
        return stage.previous.flatMap(count)
    }

    /// The step's rate from the one before, against `average`.
    func rate(_ stage: FunnelStage, average: Double? = nil) -> AnalyticsRate {
        guard stage.previous != nil else { return .missing }
        return AnalyticsStatistics.rate(count: rateCount(stage), total: rateTotal(stage), average: average)
    }

    /// The plain fraction of a step, nil without both counts.
    func fraction(_ stage: FunnelStage) -> Double? {
        guard stage.previous != nil, let count = rateCount(stage), let total = rateTotal(stage), total > 0 else { return nil }
        return Double(count) / Double(total)
    }

    /// Subscription starts per download.
    func startRate(average: Double? = nil) -> AnalyticsRate {
        AnalyticsStatistics.rate(count: starts, total: downloads, average: average)
    }

    var startFraction: Double? {
        guard let starts, let downloads, downloads > 0 else { return nil }
        return Double(starts) / Double(downloads)
    }
}
