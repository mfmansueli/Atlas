//
//  EncryptionDocument.swift
//  Atlas
//

import Foundation

/// The document an encryption declaration has in App Store Connect.
struct EncryptionDocument: Identifiable, Hashable, Sendable {
    var id: String
    var fileName: String?
    var fileSize: Int?
    /// `AWAITING_UPLOAD`, `UPLOAD_COMPLETE`, `COMPLETE` or `FAILED`.
    var state: String?

    /// Apple couldn't use it. Only App Store Connect replaces it.
    var hasFailed: Bool { state == "FAILED" }
    /// Reserved, and its file never came: the same file finishes it.
    var isAwaitingFile: Bool { state == "AWAITING_UPLOAD" }

    /// Where it is, under its name.
    var status: String {
        switch state {
        case "AWAITING_UPLOAD"?:
            String(localized: "The upload stopped. Choose the same file again.", comment: "kind:hint · Export Compliance, the declaration’s document")
        case "UPLOAD_COMPLETE"?:
            String(localized: "Apple is processing it", comment: "kind:value · Export Compliance, the declaration’s document")
        case "FAILED"?:
            String(
                localized: "Apple couldn’t process it. Replace it in App Store Connect.",
                comment: "kind:error · Export Compliance, the declaration’s document"
            )
        default:
            String(localized: "In App Store Connect", comment: "kind:value · Export Compliance, the declaration’s document")
        }
    }
}
