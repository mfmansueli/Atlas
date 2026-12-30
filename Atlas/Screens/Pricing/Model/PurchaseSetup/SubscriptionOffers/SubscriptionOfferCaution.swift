//
//  SubscriptionOfferCaution.swift
//  Atlas
//

import Foundation

/// What Apple's Help says about codes that its API doesn't document, so
/// App Store Connect may refuse the push: the sheets, the queued change and
/// the assistants' tools say it, and the codes can still go.
enum SubscriptionOfferCaution: Hashable, Sendable {
    /// A batch of one-time codes smaller or larger than the usual one.
    case batchSize(ClosedRange<Int>)
    /// A custom code with more redemptions than one takes at a time.
    case customCodeRedemptions(limit: Int)
    /// Codes that last longer than Apple's Help says.
    case lastsLong(months: Int)

    var message: String {
        switch self {
        case let .batchSize(range):
            String(
                localized: "Apple’s Help says \(range.lowerBound.formatted()) to \(range.upperBound.formatted()) codes at a time. Apple may refuse this batch.",
                comment: "kind:inline-warning · Under a batch of one-time codes outside the usual size"
            )
        case let .customCodeRedemptions(limit):
            String(
                localized: "Apple’s Help says up to \(limit.formatted()) redemptions at a time. Apple may refuse more.",
                comment: "kind:inline-warning · Under a custom code with many redemptions"
            )
        case let .lastsLong(months):
            String(
                localized: "Apple’s Help says codes last up to \(months) months. Apple may refuse a later last day.",
                comment: "kind:inline-warning · Under codes with a last day far away"
            )
        }
    }
}
