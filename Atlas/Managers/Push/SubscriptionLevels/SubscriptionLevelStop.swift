//
//  SubscriptionLevelStop.swift
//  Atlas
//

import Foundation

/// Why a plan's level wasn't sent, or Apple wouldn't take it, in Atlas's
/// words.
enum SubscriptionLevelStop: LocalizedError, Hashable, Sendable {
    /// Someone moved it in App Store Connect since Pricing read the group.
    case movedMeanwhile(plan: String, level: Int?)
    /// 409 `…UNMODIFIABLE`: Apple doesn't change a plan App Review has.
    case withAppReview(plan: String, refusal: String)

    var errorDescription: String? {
        switch self {
        case let .movedMeanwhile(plan, level):
            String(
                localized: "\(plan) is at another level in App Store Connect now (\(SubscriptionLevelText.value(level))). Refresh Pricing, then set the order again.",
                comment: "kind:error"
            )
        case let .withAppReview(plan, refusal):
            AppleErrorCopy(
                summary: String(
                    localized: "Apple didn’t let \(plan) move. If it’s with App Review, push again after the review.", comment: "kind:error"
                ),
                details: refusal
            ).text
        }
    }
}
