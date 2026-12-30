//
//  AppInfoState.swift
//  Atlas
//

import Foundation

/// The state of an app info, App Store Connect's record of the app's name,
/// subtitle, privacy policy URL and categories. Raw values are
/// `AppInfo.state`'s. There's one for the App Store and one being prepared
/// with the next version; those fields change only in the second, and only
/// while its state lets them.
enum AppInfoState: String, Hashable, Sendable, Codable {
    case prepareForSubmission = "PREPARE_FOR_SUBMISSION"
    case readyForReview = "READY_FOR_REVIEW"
    case developerRejected = "DEVELOPER_REJECTED"
    case rejected = "REJECTED"
    case waitingForReview = "WAITING_FOR_REVIEW"
    case inReview = "IN_REVIEW"
    case accepted = "ACCEPTED"
    case pendingRelease = "PENDING_RELEASE"
    case readyForDistribution = "READY_FOR_DISTRIBUTION"
    case replacedWithNewInfo = "REPLACED_WITH_NEW_INFO"
    /// A state Atlas doesn't know, or none at all: nothing can change.
    case unknown = "UNKNOWN"

    /// Reads `state`, and the names `appStoreState` used before it. Missing
    /// or new to Atlas reads as `.unknown`.
    init(apiValue: String?) {
        self = switch apiValue {
        case "READY_FOR_SALE": .readyForDistribution
        case "METADATA_REJECTED", "INVALID_BINARY": .rejected
        case "PENDING_DEVELOPER_RELEASE", "PENDING_APPLE_RELEASE", "PROCESSING_FOR_APP_STORE": .pendingRelease
        case let value?: AppInfoState(rawValue: value) ?? .unknown
        case nil: .unknown
        }
    }

    /// Name, subtitle, privacy policy URL and categories can change.
    var isEditable: Bool {
        switch self {
        case .prepareForSubmission, .readyForReview, .developerRejected, .rejected: true
        case .waitingForReview, .inReview, .accepted, .pendingRelease, .readyForDistribution, .replacedWithNewInfo, .unknown: false
        }
    }

    /// Done with: on the App Store, or replaced there.
    var isFinished: Bool {
        switch self {
        case .readyForDistribution, .replacedWithNewInfo, .accepted: true
        case .prepareForSubmission, .readyForReview, .developerRejected, .rejected, .waitingForReview, .inReview, .pendingRelease, .unknown: false
        }
    }
}
