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
    /// Page views per impression.
    case viewRate
    /// Downloads per page view.
    case downloadRate
    /// Trial starts per download.
    case trialRate
    /// Paid starts per trial start.
    case paidRate
    /// Subscription starts per download.
    case startRate

    static var names: String { allCases.map(\.rawValue).joined(separator: ", ") }

    var isRate: Bool { totalKind != nil }

    /// Whether it needs Sales and Trends, which Apple doesn't split by
    /// source or product page.
    var needsSales: Bool {
        switch self {
        case .trialStarts, .paidStarts, .subscriptionStarts, .trialRate, .paidRate, .startRate: true
        default: false
        }
    }

    /// The count, as the totals hold it.
    func count(in totals: FunnelTotals) -> Int? {
        switch self {
        case .impressions: totals.impressions
        case .pageViews, .viewRate: totals.pageViews
        case .downloads, .downloadRate: totals.downloads
        case .trialStarts, .trialRate: totals.trials
        case .paidStarts, .paidRate: totals.paid
        case .subscriptionStarts, .startRate: totals.starts
        }
    }

    /// What the count is out of, for a rate; nil for a plain count.
    func total(in totals: FunnelTotals) -> Int? {
        switch totalKind {
        case .impressions: totals.impressions
        case .pageViews: totals.pageViews
        case .downloads: totals.downloads
        case .trialStarts: totals.trials
        default: nil
        }
    }

    /// "page views", "downloads"… for the refusal's sentence.
    var countNoun: String {
        switch self {
        case .impressions: "impressions"
        case .pageViews, .viewRate: "page views"
        case .downloads, .downloadRate: "downloads"
        case .trialStarts, .trialRate: "trial starts"
        case .paidStarts, .paidRate: "paid starts"
        case .subscriptionStarts, .startRate: "subscription starts"
        }
    }

    var totalNoun: String? { totalKind?.countNoun }

    private var totalKind: FindingEvidenceMetric? {
        switch self {
        case .viewRate: .impressions
        case .downloadRate: .pageViews
        case .trialRate, .startRate: .downloads
        case .paidRate: .trialStarts
        default: nil
        }
    }
}
