//
//  DraftSubmissionItem.swift
//  Atlas
//

import Foundation

/// One thing in a draft submission: added for App Review, not sent yet.
/// Apple takes no new pictures or videos for it, and no new texts for an
/// in-app purchase or a subscription, until it's out of the draft.
struct DraftSubmissionItem: Identifiable, Hashable, Sendable {
    /// The `reviewSubmissionItems` ID, what's deleted to take it out.
    var id: String
    /// What it names, e.g. `appEvent` or `subscriptionVersion`.
    var relationship: String
    /// The event's or the version's ID.
    var resourceID: String
}
