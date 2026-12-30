//
//  ListingVersionState.swift
//  Atlas
//

import Foundation

/// An App Store version's state. Raw values are App Store Connect's
/// `appVersionState` values: every one a version can be edited or read in.
/// `REPLACED_WITH_NEW_VERSION` is left out on purpose (replaced versions
/// aren't shown), and anything Atlas doesn't know reads as `.unknown`: a
/// version that's with Apple and can't change.
enum ListingVersionState: String, Hashable, Sendable, Codable {
    case prepareForSubmission = "PREPARE_FOR_SUBMISSION"
    /// Added to a review submission that hasn't been sent yet ("Add for
    /// Review" in App Store Connect).
    case readyForReview = "READY_FOR_REVIEW"
    case developerRejected = "DEVELOPER_REJECTED"
    case rejected = "REJECTED"
    case metadataRejected = "METADATA_REJECTED"
    case invalidBinary = "INVALID_BINARY"
    case waitingForExportCompliance = "WAITING_FOR_EXPORT_COMPLIANCE"
    case waitingForReview = "WAITING_FOR_REVIEW"
    case inReview = "IN_REVIEW"
    case accepted = "ACCEPTED"
    case pendingDeveloperRelease = "PENDING_DEVELOPER_RELEASE"
    case pendingAppleRelease = "PENDING_APPLE_RELEASE"
    case processingForDistribution = "PROCESSING_FOR_DISTRIBUTION"
    case readyForDistribution = "READY_FOR_DISTRIBUTION"
    /// A state Atlas doesn't know: to read, with nothing to cancel.
    case unknown = "UNKNOWN"

    init(apiValue: String) {
        self = ListingVersionState(rawValue: apiValue) ?? Self.olderNames[apiValue] ?? .unknown
    }

    /// The state of a version to show, from App Store Connect's list of all
    /// of them. Nil for one that isn't the app's any more (replaced or
    /// taken off the App Store) or that came without a state.
    init?(listed apiValue: String?) {
        guard let apiValue, !Self.goneStates.contains(apiValue) else { return nil }
        self.init(apiValue: apiValue)
    }

    /// What `appStoreState` called states before `appVersionState`.
    private static let olderNames: [String: ListingVersionState] = [
        "READY_FOR_SALE": .readyForDistribution,
        "PROCESSING_FOR_APP_STORE": .processingForDistribution,
    ]

    private static let goneStates: Set = [
        "REPLACED_WITH_NEW_VERSION", "REMOVED_FROM_SALE", "DEVELOPER_REMOVED_FROM_SALE", "NOT_APPLICABLE",
    ]

    /// App Store Connect's own name for it, and "On the App Store" once
    /// people have it.
    var title: String {
        switch self {
        case .prepareForSubmission: String(localized: "Prepare for Submission")
        case .readyForReview: String(localized: "Ready for Review")
        case .developerRejected: String(localized: "Developer Rejected")
        case .rejected: String(localized: "Rejected")
        case .metadataRejected: String(localized: "Metadata Rejected")
        case .invalidBinary: String(localized: "Invalid Binary")
        case .waitingForExportCompliance: String(localized: "Waiting for Export Compliance")
        case .waitingForReview: String(localized: "Waiting for Review")
        case .inReview: String(localized: "In Review")
        case .accepted: String(localized: "Accepted")
        case .pendingDeveloperRelease: String(localized: "Pending Developer Release")
        case .pendingAppleRelease: String(localized: "Pending Apple Release")
        case .processingForDistribution: String(localized: "Processing for Distribution")
        case .readyForDistribution: String(localized: "On the App Store", comment: "kind:badge · an App Store version people have")
        case .unknown: String(localized: "With Apple", comment: "kind:badge · an App Store version in a state Atlas doesn’t know")
        }
    }

    /// App Store Connect accepts version-level metadata changes only before
    /// the version is submitted (a draft review submission still counts),
    /// or after it's rejected or its build turned out invalid.
    var isEditable: Bool {
        switch self {
        case .prepareForSubmission, .readyForReview, .developerRejected, .rejected, .metadataRejected, .invalidBinary: true
        case .waitingForExportCompliance, .waitingForReview, .inReview, .accepted,
             .pendingDeveloperRelease, .pendingAppleRelease, .processingForDistribution, .readyForDistribution, .unknown: false
        }
    }

    /// Screenshots and App Previews can change: a version added to a review
    /// submission that wasn't sent yet takes texts, but no images or videos.
    var takesScreenshots: Bool { isEditable && self != .readyForReview }

    /// On the App Store now.
    var isLive: Bool { self == .readyForDistribution }

    /// Submitted and not decided yet: the submission can be taken back.
    var isWithAppReview: Bool { self == .waitingForReview || self == .inReview }
}
