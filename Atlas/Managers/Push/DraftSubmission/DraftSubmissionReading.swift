//
//  DraftSubmissionReading.swift
//  Atlas
//

import Foundation

/// What reading the drafts found. An owner whose versions couldn't be read
/// is left out of `read`: what was known of it stays.
struct DraftSubmissionReading: Hashable, Sendable {
    var found: [DraftSubmissionOwner: DraftSubmissionItem] = [:]
    var read: Set<DraftSubmissionOwner> = []
}
