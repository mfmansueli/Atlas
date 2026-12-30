//
//  AppleAdsError.swift
//  Atlas
//

import Foundation

/// Why Apple Ads didn't give what was asked, with what Apple said kept
/// apart for Details.
enum AppleAdsError: Error, Hashable, Sendable {
    /// The IDs and the key don't match what Apple Ads has.
    case refused(details: String?)
    /// The key's user can't read popularity with this account.
    case notAllowed(details: String?)
    /// The key's user has no Apple Ads account yet.
    case noAccount
    /// Too many requests; Apple may say for how long.
    case tooMany(retryAfter: TimeInterval?)
    case offline(details: String?)
    /// This Mac's Keychain didn't give, keep or delete the key.
    case keychain(details: String?)
    /// Anything else Apple answered.
    case server(details: String?)

    /// The connection itself is the problem, so asking again won't help.
    var needsNewConnection: Bool {
        switch self {
        case .refused, .notAllowed, .noAccount: true
        case .tooMany, .offline, .keychain, .server: false
        }
    }

    /// The same for an account that was connected: there are no IDs on
    /// screen to check.
    var connectedCopy: AppleErrorCopy {
        guard case let .refused(details) = self else { return copy }
        return AppleErrorCopy(
            summary: String(localized: "Apple Ads no longer accepts this key. Connect again to see the score.", comment: "kind:error · Apple Ads"),
            details: details
        )
    }

    /// What happened, what to do, and Apple's own words under Details.
    var copy: AppleErrorCopy {
        switch self {
        case let .refused(details):
            AppleErrorCopy(
                summary: String(
                    localized: "Apple Ads didn’t accept these IDs. Check that you saved this key there, then paste the IDs again.",
                    comment: "kind:error · Apple Ads"
                ),
                details: details
            )
        case let .notAllowed(details):
            AppleErrorCopy(
                summary: String(
                    localized: "This user can’t read the score. In Apple Ads, give them the role API Account Read Only.", comment: "kind:error · Apple Ads"
                ),
                details: details
            )
        case .noAccount:
            AppleErrorCopy(
                summary: String(
                    localized: "This user has no Apple Ads account yet. Finish setting one up there, then connect.", comment: "kind:error · Apple Ads"
                ),
                details: nil
            )
        case .tooMany:
            AppleErrorCopy(
                summary: String(localized: "Apple Ads asked for a pause. Try again in a minute.", comment: "kind:error · Apple Ads"), details: nil
            )
        case let .offline(details):
            AppleErrorCopy(
                summary: String(localized: "Atlas can’t reach Apple Ads. Check your connection and try again.", comment: "kind:error · Apple Ads"),
                details: details
            )
        case let .keychain(details):
            AppleErrorCopy(
                summary: String(localized: "Atlas can’t use this Mac’s Keychain. Unlock it, then try again.", comment: "kind:error · Apple Ads"),
                details: details
            )
        case let .server(details):
            AppleErrorCopy(
                summary: String(localized: "Apple Ads didn’t answer. Try again in a minute.", comment: "kind:error · Apple Ads"), details: details
            )
        }
    }
}
