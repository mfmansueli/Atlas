//
//  SubscriptionEventTable.swift
//  Atlas
//

import Foundation

/// Apple's subscription event names, sorted by what they mean for
/// Analytics. The names and their event types are Apple's table, read on
/// 29 December 2026:
/// https://developer.apple.com/help/app-store-connect/reference/reporting/subscription-events
///
/// Looking for words inside a name put failed charges ("Grace Period from
/// Introductory Offer") among the trials that paid, and left out people who
/// paid after an offer code.
enum SubscriptionEventTable {
    /// What `event` is. A name Apple's table doesn't have is sorted only by
    /// a beginning that can't mean anything else; the rest is `.other`,
    /// never a paid start.
    static func kind(of event: String) -> SubscriptionEventKind {
        let name = key(event)
        if let known = kinds[name] { return known }
        return beginnings.first { name.hasPrefix($0.0) }?.1 ?? .other
    }

    /// Whether Apple's table has `event`.
    static func has(_ event: String) -> Bool {
        kinds[key(event)] != nil
    }

    /// One spelling per name: Apple mixes capitals, and older files say
    /// "Introductory Price" where newer ones say "Introductory Offer".
    private static func key(_ event: String) -> String {
        event.lowercased().trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "introductory price", with: "introductory offer")
    }

    private static let kinds: [String: SubscriptionEventKind] = {
        let lists: [(SubscriptionEventKind, [String])] = [
            (.trialStart, trialStarts), (.paidFromTrial, paidFromTrials), (.paidStart, paidStarts), (.offerStart, offerStarts),
            (.paidFromOffer, paidFromOffers), (.renewal, renewals), (.cancellation, cancellations), (.refund, refunds),
            (.billingRetry, billingRetries), (.gracePeriod, gracePeriods), (.reactivation, reactivations), (.other, others),
        ]
        var kinds: [String: SubscriptionEventKind] = [:]
        for (kind, names) in lists {
            for name in names {
                kinds[name] = kind
            }
        }
        return kinds
    }()

    private static let beginnings: [(String, SubscriptionEventKind)] = [
        ("refund", .refund), ("cancel", .cancellation), ("billing retry", .billingRetry), ("grace period", .gracePeriod), ("reactivat", .reactivation),
    ]

    /// A free trial or other introductory offer began.
    private static let trialStarts = [
        "start introductory offer",
    ]

    /// An introductory offer became a subscription at the standard price.
    private static let paidFromTrials = [
        "paid subscription from introductory offer",
        "crossgrade from introductory offer",
        "downgrade from introductory offer",
        "upgrade from introductory offer",
    ]

    /// Subscribed at the standard price with no offer before it.
    private static let paidStarts = [
        "subscribe",
    ]

    /// Began with an offer code or a marketing opt-in bonus period.
    private static let offerStarts = [
        "opt-in",
        "start offer code",
    ]

    /// An offer code, promotional or win-back offer, or a bonus period, became the standard price.
    private static let paidFromOffers = [
        "paid subscription from opt-in",
        "crossgrade from opt-in",
        "downgrade from opt-in",
        "upgrade from opt-in",
        "paid subscription from promotional offer",
        "paid subscription from promotional offer with upgrade",
        "paid subscription from promotional offer with downgrade",
        "paid subscription from offer code",
        "paid subscription from offer code with crossgrade",
        "paid subscription from offer code with downgrade",
        "paid subscription from offer code with upgrade",
        "paid subscription from win-back offer",
        "paid subscription from win-back offer with upgrade",
        "paid subscription from win-back offer with crossgrade",
        "paid subscription from win-back offer with downgrade",
    ]

    /// Paid the standard price again, also on another plan or after a failed charge. "Renew" and
    /// "Renewal from Grace Period" aren't in Apple's table; they mean what they say.
    private static let renewals = [
        "upgrade",
        "downgrade",
        "crossgrade",
        "renewal from billing retry",
        "crossgrade from billing retry",
        "downgrade from billing retry",
        "upgrade from billing retry",
        "crossgrade from grace period",
        "downgrade from grace period",
        "upgrade from grace period",
        "renew",
        "renewal from grace period",
    ]

    /// Ended.
    private static let cancellations = [
        "cancel",
        "canceled from billing retry",
        "canceled from billing grace period",
        "canceled after renewal extension",
    ]

    /// Got money back.
    private static let refunds = [
        "refund",
        "refund after renewal extension",
    ]

    /// Apple couldn’t charge, and keeps trying.
    private static let billingRetries = [
        "billing retry from introductory offer",
        "billing retry from paid subscription",
        "billing retry from opt-in",
        "billing retry from grace period",
        "billing retry from offer code",
        "billing retry from offer code with crossgrade",
        "billing retry from offer code with downgrade",
        "billing retry from offer code with upgrade",
        "billing retry from win-back offer",
        "billing retry from win-back with upgrade",
        "billing retry from win-back offer with crossgrade",
        "billing retry from win-back offer with downgrade",
    ]

    /// Apple couldn’t charge; access stays while it retries.
    private static let gracePeriods = [
        "grace period from paid subscription",
        "grace period from introductory offer",
        "grace period from promotional offer",
        "grace period from opt-in",
        "grace period from offer code",
        "grace period from win-back offer",
    ]

    /// Came back after canceling.
    private static let reactivations = [
        "reactivate to introductory offer",
        "reactivate",
        "reactivate with crossgrade",
        "reactivate with downgrade",
        "reactivate with upgrade",
        "reactivate with crossgrade to introductory offer",
        "reactivate with downgrade to introductory offer",
        "reactivate with upgrade to introductory offer",
        "reactivation to promotional offer",
        "reactivation to promotional offer with upgrade",
        "reactivation to promotional offer with downgrade",
        "reactivation to promotional offer with crossgrade",
        "reactivation to opt-in",
        "reactivation to offer code",
        "reactivation to offer code with crossgrade",
        "reactivation to offer code with downgrade",
        "reactivation to offer code with upgrade",
        "reactivation to win-back offer",
        "reactivation to win-back offer with upgrade",
        "reactivation to win-back offer with crossgrade",
        "reactivation to win-back offer with downgrade",
    ]

    /// Moved to another offer or bonus period, recovered onto one, or got an extension: no paid start and no standard-price renewal.
    private static let others = [
        "introductory offer from introductory offer",
        "promotional offer from opt-in",
        "promotional offer from opt-in with upgrade",
        "promotional offer from opt-in with downgrade",
        "promotional offer from opt-in with crossgrade",
        "promotional offer from paid subscription",
        "promotional offer from paid subscription with upgrade",
        "promotional offer from paid subscription with downgrade",
        "promotional offer from paid subscription with crossgrade",
        "promotional offer from introductory offer",
        "promotional offer from introductory offer with upgrade",
        "promotional offer from introductory offer with downgrade",
        "promotional offer from introductory offer with crossgrade",
        "introductory offer from promotional offer",
        "introductory offer from promotional offer with upgrade",
        "introductory offer from promotional offer with downgrade",
        "introductory offer from promotional offer with crossgrade",
        "opt-in from promotional offer",
        "introductory offer from paid subscription",
        "introductory offer from paid subscription with crossgrade",
        "introductory offer from paid subscription with downgrade",
        "introductory offer from paid subscription with upgrade",
        "opt-in from introductory offer",
        "introductory offer from opt-in",
        "introductory offer crossgrade from opt-in",
        "introductory offer downgrade from opt-in",
        "introductory offer upgrade from opt-in",
        "offer code from opt-in",
        "offer code from opt-in with crossgrade",
        "offer code from opt-in with downgrade",
        "offer code from opt-in with upgrade",
        "offer code from introductory offer",
        "offer code from introductory offer with crossgrade",
        "offer code from introductory offer with downgrade",
        "offer code from introductory offer with upgrade",
        "offer code from paid subscription",
        "offer code from paid subscription with crossgrade",
        "offer code from paid subscription with downgrade",
        "offer code from paid subscription with upgrade",
        "introductory offer from offer code",
        "introductory offer from offer code with crossgrade",
        "introductory offer from offer code with downgrade",
        "introductory offer from offer code with upgrade",
        "opt-in from offer code",
        "offer code from promotional offer",
        "promotional offer from offer code",
        "offer code from promotional offer with crossgrade",
        "promotional offer from offer code with crossgrade",
        "offer code from promotional offer with downgrade",
        "promotional offer from offer code with downgrade",
        "offer code from promotional offer with upgrade",
        "promotional offer from offer code with upgrade",
        "renewal extension of paid subscription",
        "renewal extension of introductory offer",
        "renewal extension of promotional offer",
        "renewal extension of offer code",
        "renewal extension of opt-in",
        "win-back offer renewal",
        "win-back offer from win-back offer with upgrade",
        "win-back offer from win-back offer with crossgrade",
        "win-back offer from win-back offer with downgrade",
        "introductory offer from win-back offer with upgrade",
        "introductory offer from win-back offer with crossgrade",
        "introductory offer from win-back offer with downgrade",
        "offer code from win-back offer",
        "offer code from win-back offer with upgrade",
        "offer code from win-back offer with crossgrade",
        "offer code from win-back offer with downgrade",
        "promotional offer from win-back offer",
        "promotional offer from win-back offer with upgrade",
        "promotional offer from win-back offer with crossgrade",
        "promotional offer from win-back offer with downgrade",
        "introductory offer from billing retry",
        "introductory offer upgrade from billing retry",
        "introductory offer crossgrade from billing retry",
        "introductory offer downgrade from billing retry",
        "opt-in from billing retry",
        "promotional offer from billing retry",
        "promotional offer from billing retry with crossgrade",
        "promotional offer from billing retry with downgrade",
        "promotional offer from billing retry with upgrade",
        "offer code from billing retry",
        "offer code from billing retry with crossgrade",
        "offer code from billing retry with downgrade",
        "offer code from billing retry with upgrade",
        "win-back offer from billing retry",
        "win-back offer from billing retry with upgrade",
        "win-back offer from billing retry with crossgrade",
        "win-back offer from billing retry with downgrade",
        "promotional offer from grace period with crossgrade",
        "promotional offer from grace period with downgrade",
        "promotional offer from grace period with upgrade",
        "introductory offer from grace period with crossgrade",
        "introductory offer from grace period with downgrade",
        "introductory offer from grace period with upgrade",
        "offer code from grace period with downgrade",
        "offer code from grace period with crossgrade",
        "offer code from grace period with upgrade",
        "offer code from grace period",
        "win-back offer from grace period with upgrade",
        "win-back offer from grace period with crossgrade",
        "win-back offer from grace period with downgrade",
    ]
}
