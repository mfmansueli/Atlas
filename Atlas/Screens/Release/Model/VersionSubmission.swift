//
//  VersionSubmission.swift
//  Atlas
//

import Foundation

/// A review submission of the app: the version and what goes to App
/// Review with it.
struct VersionSubmission: Identifiable, Hashable, Sendable {
    var id: String
    /// `READY_FOR_REVIEW`, `WAITING_FOR_REVIEW`, `IN_REVIEW`,
    /// `UNRESOLVED_ISSUES`, `CANCELING`, …
    var state: String
    var submitted: Date?
    /// The version it carries, when it carries one.
    var versionID: String?
    /// The In-App Events in it.
    var eventIDs: [String] = []
    /// Each event's item in it, by event id: what a draft loses when the
    /// event is unticked.
    var eventItemIDs: [String: String] = [:]

    /// Made but not sent: items can still be added.
    var isOpen: Bool { state == "READY_FOR_REVIEW" }

    /// App Review sent something back and waits for an answer.
    var hasUnresolvedIssues: Bool { state == "UNRESOLVED_ISSUES" }

    /// Sent and not decided yet: it can be taken back, also once App Review
    /// has started (Apple's "Remove a submission from review").
    var canCancel: Bool { state == "WAITING_FOR_REVIEW" || state == "IN_REVIEW" }

    /// Taken back, and App Store Connect is still taking it out.
    var isCanceling: Bool { state == "CANCELING" }
}
