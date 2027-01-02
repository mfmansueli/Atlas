//
//  FindingEvidenceMetric.swift
//  Atlas
//

import Foundation

/// What a finding's structured evidence counts: one of the funnel's counts,
/// or a rate (`count` of `total`) the get_analytics_ tools give.
enum FindingEvidenceMetric: String, Hashable, Sendable, CaseIterable {
    case impressions
    case pageViews
    case downloads
    case trialStarts
    case paidStarts
    case subscriptionStarts
    /// Page views per impression, without the ones from links.
    case viewRate
    /// Downloads that opened the page first, per page view.
    case downloadRate
    /// Trial starts per download.
    case trialRate
    /// Trials that became paid, of the trials that ended.
    case paidRate
    /// Subscription starts per download.
    case startRate

    static var names: String { allCases.map(\.rawValue).joined(separator: ", ") }

    var isRate: Bool { totalNoun != nil }

    /// Whether it needs Sales and Trends, which Apple doesn't split by
    /// source or product page.
    var needsSales: Bool {
        switch self {
        case .trialStarts, .paidStarts, .subscriptionStarts, .trialRate, .paidRate, .startRate: true
        default: false
        }
    }

    /// The funnel step whose rate it is: counted the way the step is
    /// (`FunnelTotals.rateCount`), so evidence is checked against the rate
    /// the tools gave.
    private var step: FunnelStage? {
        switch self {
        case .viewRate: .pageViews
        case .downloadRate: .downloads
        case .trialRate: .trials
        case .paidRate: .paid
        default: nil
        }
    }

    /// The count, as the totals hold it.
    func count(in totals: FunnelTotals) -> Int? {
        if let step { return totals.rateCount(step) }
        return switch self {
        case .impressions: totals.impressions
        case .pageViews: totals.pageViews
        case .downloads: totals.downloads
        case .trialStarts: totals.trials
        case .paidStarts: totals.paid
        case .subscriptionStarts, .startRate: totals.starts
        case .viewRate, .downloadRate, .trialRate, .paidRate: nil
        }
    }

    /// What the count is out of, for a rate; nil for a plain count.
    func total(in totals: FunnelTotals) -> Int? {
        if let step { return totals.rateTotal(step) }
        return self == .startRate ? totals.downloads : nil
    }

    /// "page views", "downloads"… for the refusal's sentence.
    var countNoun: String {
        switch self {
        case .impressions: "impressions"
        case .pageViews, .viewRate: "page views"
        case .downloads: "downloads"
        case .downloadRate: "downloads from the page"
        case .trialStarts, .trialRate: "trial starts"
        case .paidStarts: "paid starts"
        case .paidRate: "trials that became paid"
        case .subscriptionStarts, .startRate: "subscription starts"
        }
    }

    /// What a rate is out of; nil for a plain count.
    var totalNoun: String? {
        switch self {
        case .viewRate: "impressions"
        case .downloadRate: "page views"
        case .trialRate, .startRate: "downloads"
        case .paidRate: "trials that ended"
        default: nil
        }
    }
}
