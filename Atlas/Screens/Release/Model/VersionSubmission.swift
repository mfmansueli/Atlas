//
//  VersionSubmission.swift
//  Atlas
//

import Foundation

/// A review submission of the app: what goes to App Review together, with
/// a version or without one. Apple takes one of each, for each platform.
struct VersionSubmission: Identifiable, Hashable, Codable, Sendable {
    var id: String
    /// `READY_FOR_REVIEW`, `WAITING_FOR_REVIEW`, `IN_REVIEW`,
    /// `UNRESOLVED_ISSUES`, `CANCELING`, …
    var state: String
    var submitted: Date?
    /// The version it carries, when it carries one.
    var versionID: String?
    /// Everything in it, the version too, once read.
    var items: [ReviewSubmissionItem]

    init(id: String, state: String, submitted: Date? = nil, versionID: String? = nil, items: [ReviewSubmissionItem] = []) {
        self.id = id
        self.state = state
        self.submitted = submitted
        self.versionID = versionID ?? items.first { $0.part.kind == .version && !$0.isRemoved }?.part.resourceID
        self.items = items
    }

    /// With only its In-App Events known.
    init(id: String, state: String, submitted: Date? = nil, versionID: String? = nil, eventIDs: [String]) {
        self.init(
            id: id, state: state, submitted: submitted, versionID: versionID,
            items: eventIDs.map { ReviewSubmissionItem(id: "item-\($0)", kind: .event, resourceID: $0, state: .readyForReview) }
        )
    }

    /// What's still in it: not what was taken out.
    var activeItems: [ReviewSubmissionItem] { items.filter { !$0.isRemoved } }

    var parts: Set<ReviewItemPart> { Set(activeItems.map(\.part)) }

    /// The In-App Events in it.
    var eventIDs: [String] {
        activeItems.filter { $0.part.kind == .event }.map(\.part.resourceID)
    }

    var rejectedItems: [ReviewSubmissionItem] { items.filter { $0.state == .rejected } }

    /// Made but not sent: items can still be added.
    var isOpen: Bool { state == "READY_FOR_REVIEW" }

    /// App Review sent something back and waits for an answer. Nothing can
    /// be added to it.
    var hasUnresolvedIssues: Bool { state == "UNRESOLVED_ISSUES" }

    /// Sent and not decided yet: it can be taken back, also once App Review
    /// has started (Apple's "Remove a submission from review").
    var canCancel: Bool { state == "WAITING_FOR_REVIEW" || state == "IN_REVIEW" }

    /// Taken back, and App Store Connect is still taking it out.
    var isCanceling: Bool { state == "CANCELING" }

    /// Apple is looking at it.
    var isInReview: Bool { state == "IN_REVIEW" }

    /// App Review finished with it.
    var isComplete: Bool { state == "COMPLETE" }

    /// It takes one of the two places Apple gives a platform.
    var takesPlace: Bool { !isOpen && !isComplete }

    func contains(_ part: ReviewItemPart) -> Bool { parts.contains(part) }

    func item(of part: ReviewItemPart) -> ReviewSubmissionItem? {
        activeItems.first { $0.part == part }
    }
}
