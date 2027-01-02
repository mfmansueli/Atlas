//
//  SampleRecord.swift
//  Atlas
//

import Foundation

/// What the person did in the Sample App, as `SampleLedger` saves it.
struct SampleRecord: Codable, Sendable {
    /// The day the sample was last opened: its dates move on from there.
    var day: Date
    /// The changes pushed in the sample, newest value per change.
    var pushed: [PendingChange] = []
    /// The nominations as pushed; nil while they are the made-up ones.
    var nominations: [Nomination]?
    /// Where 1.4 is on its way to the App Store.
    var phase = SampleReleasePhase.prepare
    /// How 1.4 goes out once approved, as last chosen; nil while nobody
    /// changed it.
    var releaseType: String?
    var releaseDate: Date?
    var isPhased: Bool?
    /// What the sample's App Review has.
    var submissions: [VersionSubmission] = []
    /// The review an approved version came out of.
    var finished: VersionSubmission?
    /// What the sample's App Review approved, by resource ID.
    var approved: Set<String> = []
    /// What was taken back from a review, by resource ID.
    var takenBack: Set<String> = []
}
