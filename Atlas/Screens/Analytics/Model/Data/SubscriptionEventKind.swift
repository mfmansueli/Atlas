//
//  SubscriptionEventKind.swift
//  Atlas
//

import Foundation

/// What Analytics makes of Sales and Trends' subscription events. Apple
/// has about 180 event names; `SubscriptionEventTable` sorts them.
enum SubscriptionEventKind: String, Hashable, Sendable, Codable {
    /// A free trial or other introductory offer began.
    case trialStart
    /// An introductory offer became a paid subscription.
    case paidFromTrial
    /// Subscribed at the standard price without a trial.
    case paidStart
    /// Began with an offer code or a marketing opt-in bonus period.
    case offerStart
    /// An offer that isn't introductory (offer code, promotional, win-back,
    /// opt-in) became a subscription at the standard price.
    case paidFromOffer
    case renewal
    case cancellation
    case refund
    case billingRetry
    /// Apple couldn't charge, and Billing Grace Period keeps the access on.
    case gracePeriod
    case reactivation
    case other

    /// Sorts one of Apple's event names, e.g. "Paid Subscription from
    /// Introductory Offer" (older reports say "…Introductory Price").
    init(event: String) {
        self = SubscriptionEventTable.kind(of: event)
    }
}
