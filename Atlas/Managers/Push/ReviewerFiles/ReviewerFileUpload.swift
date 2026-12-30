//
//  ReviewerFileUpload.swift
//  Atlas
//

import Foundation

/// A file for the reviewer as App Store Connect returns it to a push.
struct ReviewerFileUpload: Hashable, Sendable {
    var id: String
    var fileName: String?
    var fileSize: Int?
    /// MD5, lowercase hex, once it was committed.
    var checksum: String?
    /// `AWAITING_UPLOAD`, `UPLOAD_COMPLETE`, `COMPLETE` or `FAILED`.
    var state: String?
    /// Apple's words when it failed.
    var problem: String?

    init?(resource: [String: Any]) {
        guard let id = resource["id"] as? String else { return nil }
        self.id = id
        let attributes = resource["attributes"] as? [String: Any]
        fileName = attributes?["fileName"] as? String
        fileSize = attributes?["fileSize"] as? Int
        checksum = (attributes?["sourceFileChecksum"] as? String)?.lowercased()
        let delivery = attributes?["assetDeliveryState"] as? [String: Any]
        state = delivery?["state"] as? String
        let errors = delivery?["errors"] as? [[String: Any]] ?? []
        let words = errors.compactMap { ($0["description"] ?? $0["code"]) as? String }.joined(separator: " ")
        problem = words.isEmpty ? nil : words
    }

    var isComplete: Bool { state == "COMPLETE" }
    var isFailed: Bool { state == "FAILED" }
    /// Reserved, and its parts never came.
    var isAbandoned: Bool { state == "AWAITING_UPLOAD" }
}
