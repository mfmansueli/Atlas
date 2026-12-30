//
//  ReviewSubmissionItem.swift
//  Atlas
//

import Foundation

/// One thing in a review submission, as App Store Connect has it.
struct ReviewSubmissionItem: Identifiable, Hashable, Codable, Sendable {
    enum State: String, Hashable, Codable, Sendable {
        case readyForReview = "READY_FOR_REVIEW"
        case accepted = "ACCEPTED"
        case approved = "APPROVED"
        case rejected = "REJECTED"
        case removed = "REMOVED"
    }

    /// The item's own ID: what taking it out names.
    var id: String
    var part: ReviewItemPart
    var state: State?
    /// The name its resource came with; nil when it carries none.
    var name: String?

    init(id: String, part: ReviewItemPart, state: State? = nil, name: String? = nil) {
        self.id = id
        self.part = part
        self.state = state
        self.name = name
    }

    init(id: String, kind: ReviewItemKind, resourceID: String, state: State? = nil, name: String? = nil) {
        self.init(id: id, part: ReviewItemPart(kind: kind, resourceID: resourceID), state: state, name: name)
    }

    /// Taken out of it: Apple keeps the item, and nothing comes of it.
    var isRemoved: Bool { state == .removed }
}
