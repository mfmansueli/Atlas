//
//  DraftSubmissionCheck.swift
//  Atlas
//

import Foundation

/// One app Review & Push looks up in App Store Connect: what its queued
/// changes and screenshots write into.
struct DraftSubmissionCheck: Hashable, Sendable {
    var appID: StoreApp.ID
    /// App Store versions whose screenshots can't go now.
    var versions: [String]
    var owners: Set<DraftSubmissionOwner>
}
