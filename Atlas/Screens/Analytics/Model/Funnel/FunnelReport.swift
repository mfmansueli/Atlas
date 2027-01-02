//
//  FunnelReport.swift
//  Atlas
//

import Foundation

/// The Funnel view's content for one app and period.
struct FunnelReport: Hashable, Sendable {
    /// Days asked for: 7, 28 or 90.
    var days: Int
    var period: AnalyticsPeriod
    /// nil when the app has less than two periods of data.
    var previous: AnalyticsPeriod?
    /// Less than one full period of data: counts and rates, no verdicts.
    var isNew: Bool
    var steps: [FunnelStep]
    var totals: FunnelTotals
    var previousTotals: FunnelTotals?
    var callout: FunnelCallout
    /// The line under the funnel about what's missing or how to read it.
    var note: String?
    var noteIsWarning = false
    /// Downloads per impression, search and browse only: the headline
    /// conversion, since many downloads skip the page (Get in search
    /// results) and links have no impressions.
    var impressionRate: AnalyticsRate = .missing
    /// Downloads per impression against the previous period, source by
    /// source (each source at its own earlier rate), so a shift from
    /// search to browse isn't read as a worse page; nil without one.
    var impressionComparison: PeriodComparison?
    /// Why a store page rate fell when no source got worse: the first in
    /// the funnel's order; nil when none did.
    var channelMix: ChannelMix?

    func step(_ stage: FunnelStage) -> FunnelStep? {
        steps.first { $0.stage == stage }
    }

    /// The step that lost the most people, among the ones whose rate surely
    /// fell: what it lost at its earlier rate, carried to the funnel's end
    /// at the later steps' rates, so every step is counted in the same
    /// people (downloads, or paid starts with a subscription).
    var worstStep: FunnelStep? {
        steps
            .compactMap { step in loss(step).map { (step, $0) } }
            .max { $0.1 < $1.1 }?.0
    }

    /// People `step` lost against its previous rate, carried to the end of
    /// the funnel; nil unless its rate surely fell.
    func loss(_ step: FunnelStep) -> Double? {
        guard var lost = lost(step) else { return nil }
        for later in steps.drop(while: { $0.stage != step.stage }).dropFirst() {
            guard let fraction = carried(later.stage) else { break }
            lost *= min(fraction, 1)
        }
        return lost
    }

    /// How many more the step would have at its previous rate, in its own
    /// people; nil unless its rate surely fell.
    func lost(_ step: FunnelStep) -> Double? {
        guard let comparison = step.comparison, comparison.outcome.isLower,
              let points = comparison.points, let entered = totals.rateTotal(step.stage)
        else { return nil }
        // The points are source by source: what the page lost, not the mix.
        return max(0, -points / 100) * Double(entered)
    }

    /// The share of people a later step keeps, only to size the losses in
    /// the same people. Where the downloads from the page are unknown,
    /// every download stands in: never shown as a rate.
    func carried(_ stage: FunnelStage) -> Double? {
        if let fraction = totals.fraction(stage) { return fraction }
        guard stage == .downloads, totals.lacksPageDownloads, let downloads = totals.downloads, let views = totals.pageViews, views > 0 else {
            return nil
        }
        return Double(downloads) / Double(views)
    }

    /// Some of the days compared don't say which downloads opened the page,
    /// so downloads per page view is unknown or can't be compared.
    var lacksPageDownloads: Bool {
        totals.lacksPageDownloads || previousTotals?.lacksPageDownloads == true
    }

    /// "Oct 13–Nov 9 · compared with Sep 15–Oct 12".
    var rangeText: String {
        guard let previous else { return String(localized: "\(period.text) · no earlier period to compare yet") }
        return String(localized: "\(period.text) · compared with \(previous.text)")
    }
}
