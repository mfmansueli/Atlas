//
//  ReviewerFile.swift
//  Atlas
//

import Foundation

/// A file for the reviewer App Store Connect has with a version's App Review
/// details (`appStoreReviewAttachments`): a demo video, a license.
struct ReviewerFile: Identifiable, Hashable, Sendable {
    /// How far Apple got with it.
    enum State: Hashable, Sendable {
        case ready
        case processing
        /// Apple couldn't read it.
        case failed
    }

    var id: String
    var fileName: String
    /// In bytes; nil when App Store Connect didn't say.
    var fileSize: Int?
    var state = State.ready

    /// "demo.mp4 · 24 MB".
    var summary: String { Self.summary(fileName: fileName, fileSize: fileSize) }

    static func summary(fileName: String, fileSize: Int?) -> String {
        [fileName, fileSize.map(sizeText)].compactMap(\.self).joined(separator: " · ")
    }

    /// "24 MB".
    static func sizeText(_ bytes: Int) -> String {
        Int64(bytes).formatted(.byteCount(style: .file))
    }
}
