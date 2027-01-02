//
//  BuildUploadAttributes.swift
//  Atlas
//

import Foundation

/// A `buildUploads` resource: one try to send a build, from Xcode or
/// Xcode Cloud, also when no build came out of it.
struct BuildUploadAttributes: Decodable, Sendable {
    /// Where the try is, with what Apple says about it.
    struct Progress: Decodable, Sendable {
        /// `AWAITING_UPLOAD`, `PROCESSING`, `FAILED` or `COMPLETE`.
        var state: String?
        var errors: [Detail]?
        var warnings: [Detail]?
        var infos: [Detail]?
    }

    /// Apple's code and text. Apple publishes no list of the codes.
    struct Detail: Decodable, Sendable {
        var code: String?
        var description: String?
    }

    /// The version, e.g. "1.4".
    var cfBundleShortVersionString: String?
    /// The build number, e.g. "212".
    var cfBundleVersion: String?
    var platform: String?
    var createdDate: String?
    /// Empty until Apple has the whole file.
    var uploadedDate: String?
    var state: Progress?
}
