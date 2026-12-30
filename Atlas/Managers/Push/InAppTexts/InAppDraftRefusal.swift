//
//  InAppDraftRefusal.swift
//  Atlas
//

import Foundation

/// App Store Connect wouldn't make a draft version of a group's,
/// subscription's or purchase's texts, e.g. while the newest one is
/// waiting for App Review. Says which version and what to do, with Apple's
/// own words in Details.
struct InAppDraftRefusal: LocalizedError, Equatable, Sendable {
    /// The newest version's number and state, if the list had one.
    var latestVersion: Int?
    var latestState: String?
    var refusal: AppStoreConnectError

    /// States that keep the texts until App Review is done with them.
    static let inReviewStates: Set<String> = ["READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW"]

    var errorDescription: String? {
        AppleErrorCopy(summary: summary, details: refusal.pushFailureText).text
    }

    private var summary: String {
        guard let latestState, Self.inReviewStates.contains(latestState) else {
            return String(localized: "Apple didn’t make a new version for these texts. See Details, then push again.", comment: "kind:error")
        }
        let version = latestVersion.map { String(localized: "Version \($0)") } ?? String(localized: "The current version")
        return String(localized: """
        \(version) of these texts is \(Self.title(of: latestState)). Push again after App Review, or remove it from \
        review in App Store Connect first.
        """, comment: "kind:error")
    }

    /// "Waiting for Review", as App Store Connect names the state.
    static func title(of state: String) -> String {
        switch state {
        case "READY_FOR_REVIEW": String(localized: "in a review submission")
        case "WAITING_FOR_REVIEW": String(localized: "Waiting for Review")
        case "IN_REVIEW": String(localized: "In Review")
        default: state
        }
    }
}
