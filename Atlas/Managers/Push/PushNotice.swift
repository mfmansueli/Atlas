//
//  PushNotice.swift
//  Atlas
//

import Foundation

/// What the workspace banner says after a push stopped or partly failed.
enum PushNotice: Hashable, Sendable {
    /// No connection: "Edits stay queued on this Mac".
    case offline
    /// The hourly quota ran out during a push. Nothing goes on by itself:
    /// Apple's hour is rolling, so no time is promised either.
    case rateLimited
    /// The hourly quota ran out while a section was read.
    case readsRateLimited
    /// Apple returned an error that stopped the push, with its text.
    case apiError(String)
    /// Some changes failed: "2 of 26 failed".
    case partialFailure(failed: Int, total: Int)

    var kind: BannerKind {
        switch self {
        case .offline: .offline
        case .rateLimited, .readsRateLimited: .rateLimited
        case .apiError: .apiError
        case .partialFailure: .partialFailure
        }
    }

    var title: String {
        switch self {
        case .offline:
            String(localized: "You’re offline")
        case .rateLimited, .readsRateLimited:
            String(localized: "App Store Connect's hourly limit was reached")
        case .apiError:
            String(localized: "App Store Connect returned an error. Try again.")
        case let .partialFailure(failed, total):
            String(localized: "\(failed) of \(total) changes failed to push")
        }
    }

    var message: String {
        switch self {
        case .offline:
            String(localized: "Edits stay queued on this Mac. Push again when you're back online.")
        case .rateLimited:
            String(
                localized: "What wasn’t sent stays in Review & Push. Push again in a few minutes.",
                comment: "kind:banner · Apple’s hourly limit stopped a push"
            )
        case .readsRateLimited:
            String(localized: "Try again in a few minutes.", comment: "kind:banner")
        case let .apiError(text):
            text
        case .partialFailure:
            String(localized: "Failed changes stay in Review & Push with Apple's reason.")
        }
    }
}
