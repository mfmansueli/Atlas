//
//  ChosenReviewerFile.swift
//  Atlas
//

import Foundation

/// A file the person chose for the reviewer, or for an encryption
/// declaration, copied to this Mac's Atlas
/// folder (`ReviewerFileFolder`) until the push uploads these exact bytes.
struct ChosenReviewerFile: Identifiable, Hashable, Sendable {
    var id: String
    /// The name it had, and the name App Store Connect gets.
    var fileName: String
    var fileSize: Int
    /// The bytes' MD5, as App Store Connect reports it back: that's how a
    /// push that stopped knows the file is up.
    var checksum: String
    /// Where the push reads it.
    var path: String
}
