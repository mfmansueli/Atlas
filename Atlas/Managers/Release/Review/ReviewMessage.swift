//
//  ReviewMessage.swift
//  Atlas
//

import Foundation

/// A retention message's version that can go to App Review.
struct ReviewMessage: Hashable, Sendable {
    var id: String
    var name: String
    var versionID: String
    var wasRejected = false

    /// It can go to App Review: not sent, or back from it.
    static let submittableStates: Set<String> = ["PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "REJECTED", "DEVELOPER_REJECTED"]
}
