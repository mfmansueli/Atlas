//
//  FoundKeyFile.swift
//  Atlas
//

import Foundation

/// A key file Atlas found in Downloads (board 102): the key itself, the
/// Key ID its `AuthKey_<KEYID>.p8` name gives, and when it was downloaded.
struct FoundKeyFile: Equatable, Sendable {
    var key: ImportedPrivateKey
    /// From the file's name; nil when the name doesn't hold a valid one.
    var keyID: String?
    /// When the file arrived in Downloads; nil when the Mac doesn't say.
    var downloadedAt: Date?

    init(key: ImportedPrivateKey, downloadedAt: Date? = nil) {
        self.key = key
        keyID = KeyFileName.keyID(from: key.fileName)
        self.downloadedAt = downloadedAt
    }

    var fileName: String { key.fileName }
}
