//
//  PurchaseVersionStage.swift
//  Atlas
//

import Foundation

/// Where a version of a purchase (its picture and texts) stands with App
/// Review, out of the states App Store Connect names.
enum PurchaseVersionStage: Hashable, Sendable {
    /// Not sent yet: it's reviewed when the version is submitted.
    case readyToSubmit
    case inReview
    case approved
    case rejected
    /// A newer one took its place.
    case replaced

    init(state: String?) {
        switch state {
        // Accepted: Apple said yes, and the rest of the submission waits.
        case "WAITING_FOR_REVIEW", "IN_REVIEW", "ACCEPTED": self = .inReview
        case "APPROVED": self = .approved
        case "REJECTED": self = .rejected
        case "REPLACED_WITH_NEW_VERSION": self = .replaced
        default: self = .readyToSubmit
        }
    }
}
