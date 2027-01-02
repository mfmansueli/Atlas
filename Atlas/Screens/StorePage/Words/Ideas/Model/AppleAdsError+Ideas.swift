//
//  AppleAdsError+Ideas.swift
//  Atlas
//

import Foundation

extension AppleAdsError {
    /// The same as `connectedCopy` for the lists of ideas: those two speak
    /// of the score.
    var ideasCopy: AppleErrorCopy {
        switch self {
        case let .refused(details):
            AppleErrorCopy(
                summary: String(
                    localized: "Apple Ads no longer accepts this key. Connect again to see the ideas.", comment: "kind:error · Ideas from Apple"
                ),
                details: details
            )
        case let .notAllowed(details):
            AppleErrorCopy(
                summary: String(
                    localized: "Apple Ads doesn’t let this user read ideas. Check the user’s role there.", comment: "kind:error · Ideas from Apple"
                ),
                details: details
            )
        case .noAccount, .tooMany, .offline, .keychain, .server: connectedCopy
        }
    }
}
