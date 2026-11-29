//
//  OfferMetric.swift
//  Atlas
//

import Foundation

/// What Pricing → Results reads for an offer or price change (board 101).
/// Trials count the offer's own subscription; paid starts count every
/// subscription of the app, since an offer on one can move people off
/// another. Trial → paid is Subscriptions' definition: trials that became
/// paid of the trials that ended (`FunnelTotals.paidFromTrial` ÷
/// `trialsEnded`).
enum OfferMetric: String, CaseIterable, Hashable, Sendable {
    case trialStartsPerDownload
    case trialToPaid
    case paidWithoutTrial
    /// What matters: paid starts, with a trial or without, per download.
    case paidPerDownload

    var label: String {
        switch self {
        case .trialStartsPerDownload: String(localized: "Trial starts per download", comment: "kind:label")
        case .trialToPaid: String(localized: "Trial → paid", comment: "kind:label")
        case .paidWithoutTrial: String(localized: "Paid without a trial", comment: "kind:label")
        case .paidPerDownload: String(localized: "Paid per download", comment: "kind:label")
        }
    }

    /// Counts the offer's trials: nothing to read where there's no offer.
    var readsTrials: Bool {
        self == .trialStartsPerDownload || self == .trialToPaid
    }

    /// Divided by downloads, so today's traffic says how long an answer takes.
    var isPerDownload: Bool { self != .trialToPaid }

    /// This metric's count of its total in `counts`.
    func fraction(in counts: OfferCounts) -> OfferFraction {
        switch self {
        case .trialStartsPerDownload: OfferFraction(count: counts.trials, total: counts.downloads)
        case .trialToPaid: OfferFraction(count: counts.paidFromTrial, total: counts.trialsEnded)
        case .paidWithoutTrial: OfferFraction(count: counts.directPurchases, total: counts.downloads)
        case .paidPerDownload: OfferFraction(count: counts.paid, total: counts.downloads)
        }
    }
}
