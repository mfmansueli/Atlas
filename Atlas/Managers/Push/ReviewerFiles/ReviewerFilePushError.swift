//
//  ReviewerFilePushError.swift
//  Atlas
//

import Foundation

/// Why a file for the reviewer didn't reach App Store Connect.
enum ReviewerFilePushError: LocalizedError, Equatable {
    /// The transport can't send file parts (a DEBUG scene's).
    case cannotUpload
    /// The copy left this Mac's Atlas folder.
    case fileMissing(fileName: String)
    /// The version has no App Review details to keep it with.
    case noContact
    /// Apple's processing said `FAILED`.
    case refused(fileName: String, details: String?)
    case timedOut(fileName: String)

    var errorDescription: String? {
        switch self {
        case .cannotUpload:
            String(localized: "This connection can’t push files.")
        case let .fileMissing(fileName):
            String(
                localized: "“\(fileName)” isn’t on this Mac anymore. Remove it in App Review and add it again.",
                comment: "kind:error · Review & Push, a file for the reviewer"
            )
        case .noContact:
            String(
                localized: "This version has no App Review contact yet. Add it in App Information, then push again.",
                comment: "kind:error · Review & Push, a file for the reviewer"
            )
        case let .refused(fileName, details):
            details.map { String(localized: "App Store Connect couldn’t process “\(fileName)”: \($0)", comment: "kind:error") }
                ?? String(localized: "App Store Connect couldn’t process “\(fileName)”.", comment: "kind:error")
        case let .timedOut(fileName):
            String(
                localized: "Apple is still processing “\(fileName)”. Push again later to check it.",
                comment: "kind:error · Review & Push, a file for the reviewer"
            )
        }
    }
}
