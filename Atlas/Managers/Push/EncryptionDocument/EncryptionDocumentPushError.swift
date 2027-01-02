//
//  EncryptionDocumentPushError.swift
//  Atlas
//

import Foundation

/// Why an encryption declaration's document didn't reach App Store Connect.
enum EncryptionDocumentPushError: LocalizedError, Equatable {
    /// The transport can't send file parts (a DEBUG scene's).
    case cannotUpload
    /// The copy left this Mac's Atlas folder.
    case fileMissing(fileName: String)
    /// The declaration has another document, and Apple deletes none.
    case hasAnother(fileName: String?)
    /// Apple's processing said `FAILED`.
    case refused(fileName: String)
    case timedOut(fileName: String)

    var errorDescription: String? {
        switch self {
        case .cannotUpload:
            String(localized: "This connection can’t push files.")
        case let .fileMissing(fileName):
            String(
                localized: "“\(fileName)” isn’t on this Mac anymore. Choose it again in Export Compliance.",
                comment: "kind:error · Review & Push, an encryption document"
            )
        case let .hasAnother(fileName?):
            String(
                localized: "The declaration already has “\(fileName)”. Replace it in App Store Connect.",
                comment: "kind:error · Review & Push, an encryption document"
            )
        case .hasAnother:
            String(
                localized: "The declaration already has a document. Replace it in App Store Connect.",
                comment: "kind:error · Review & Push, an encryption document"
            )
        case let .refused(fileName):
            String(
                localized: "Apple couldn’t process “\(fileName)”. Replace it in App Store Connect.",
                comment: "kind:error · Review & Push, an encryption document"
            )
        case let .timedOut(fileName):
            String(
                localized: "Apple is still processing “\(fileName)”. Push again later to check it.",
                comment: "kind:error · Review & Push, a file for the reviewer"
            )
        }
    }
}
