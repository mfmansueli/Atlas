//
//  FunnelTotals+Facts.swift
//  Atlas
//

import Foundation

/// How Apple's rows add up to the funnel's counts. One way for a period, a
/// day on a chart, a product page's row and the assistant's check, so their
/// rates can't count differently.
extension FunnelTotals {
    /// The store page's counts over `facts`. `isComplete` is false when
    /// some of their days were read before Atlas kept the downloads without
    /// a page.
    static func storePage(_ facts: some Sequence<EngagementFact>, isComplete: Bool) -> FunnelTotals {
        var impressions = 0, pageViews = 0, downloads = 0, seenPageViews = 0, seenDownloads = 0
        var inputs = EngagementInputs(isComplete: isComplete)
        for fact in facts {
            impressions += fact.impressions
            pageViews += fact.pageViews
            downloads += fact.downloads
            seenPageViews += fact.seenPageViews
            if fact.isSeenFirst { seenDownloads += fact.downloads }
            inputs.add(fact)
        }
        return FunnelTotals(
            impressions: impressions, pageViews: pageViews, downloads: downloads,
            seenPageViews: seenPageViews, seenDownloads: seenDownloads, inputs: inputs
        )
    }

    /// Sets the trials, starts and paid counts to what `events` say: zero
    /// without any.
    mutating func countSales(_ events: some Sequence<SubscriptionEventFact>) {
        var trials = 0, converted = 0, lapsed = 0, direct = 0, offerStarts = 0, fromOffers = 0
        for event in events {
            switch event.kind {
            case .trialStart: trials += event.quantity
            case .paidFromTrial: converted += event.quantity
            case .paidStart: direct += event.quantity
            case .offerStart: offerStarts += event.quantity
            case .paidFromOffer: fromOffers += event.quantity
            // A trial canceled before any paid period ended without paying
            // (Subscriptions' `trialOutcome`).
            case .cancellation where event.paidPeriods == 0: lapsed += event.quantity
            default: break
            }
        }
        self.trials = trials
        paid = converted + direct + fromOffers
        paidFromTrial = converted
        trialsEnded = converted + lapsed
        directPurchases = direct
        paidFromOffers = fromOffers
        starts = trials + direct + offerStarts
    }
}
