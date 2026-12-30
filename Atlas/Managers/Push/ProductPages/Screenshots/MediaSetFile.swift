//
//  MediaSetFile.swift
//  Atlas
//

import Foundation

/// A screenshot or App Preview a set has in App Store Connect, as far as a
/// push needs to know it again: the MD5 it was committed with says it's the
/// same file, so a push that stopped halfway goes on with what it sent.
struct MediaSetFile: Hashable, Sendable {
    var id: String
    var fileName = ""
    var fileSize: Int?
    /// The MD5 of the file; nil until its upload is committed.
    var checksum: String?
    /// `AWAITING_UPLOAD`, `UPLOAD_COMPLETE`, `PROCESSING`, `COMPLETE` or
    /// `FAILED`.
    var state: String?

    /// Apple has this very file, processed or not: it isn't sent again.
    func holds(checksum: String) -> Bool {
        guard let own = self.checksum, state != "AWAITING_UPLOAD", state != "FAILED" else { return false }
        return own.caseInsensitiveCompare(checksum) == .orderedSame
    }

    /// Reserved for `upload` and never finished: a push lost its connection
    /// before it could take the reservation back.
    func isLeftover(of upload: MediaSetUpload) -> Bool {
        state == "AWAITING_UPLOAD" && fileName == upload.file.fileName && fileSize == upload.data.count
    }
}
