//
//  StoreVersionStage.swift
//  Atlas
//

import Foundation

/// Where an app's next version is. A phased release counts as on the App
/// Store. Whether the app has anything there yet is
/// `StoreVersionContext.isFirstVersion`, since a first version goes through
/// these stages too.
enum StoreVersionStage: Hashable, Sendable {
    /// Only the version on the App Store: nothing is written for the next
    /// one yet.
    case notStarted
    /// Being written, here or in App Store Connect.
    case writing
    /// Apple rejected it; its texts can change again.
    case rejected
    /// Sent, and nobody at Apple has opened it yet.
    case waitingForApple
    case inReview
    /// Approved; the person releases it.
    case approvedWaitingForPerson
    /// Approved; Apple releases it, or is putting it on the App Store.
    case approvedWaitingForApple

    /// The stage of a version App Store Connect has that isn't live. One in
    /// a state Atlas doesn't know is with Apple.
    init(state: ListingVersionState) {
        self = switch state {
        case .prepareForSubmission, .readyForReview, .developerRejected, .invalidBinary: .writing
        case .rejected, .metadataRejected: .rejected
        case .waitingForReview, .waitingForExportCompliance, .unknown: .waitingForApple
        case .inReview: .inReview
        case .pendingDeveloperRelease: .approvedWaitingForPerson
        case .accepted, .pendingAppleRelease, .processingForDistribution: .approvedWaitingForApple
        case .readyForDistribution: .notStarted
        }
    }

    /// Sent to Apple, or approved and not out yet: its texts, screenshots
    /// and General page are to read.
    var isWithApple: Bool {
        switch self {
        case .waitingForApple, .inReview, .approvedWaitingForPerson, .approvedWaitingForApple: true
        case .notStarted, .writing, .rejected: false
        }
    }
}
