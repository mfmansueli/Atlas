//
//  PromotedPushError.swift
//  Atlas
//

import Foundation

/// Why a promoted purchase's change didn't reach App Store Connect.
enum PromotedPushError: LocalizedError, Equatable {
    /// The transport can't send file parts (a DEBUG scene's).
    case cannotUpload
    /// The file left Atlas's folder on this Mac.
    case fileMissing(fileName: String)
    /// Apple's processing said `FAILED`.
    case refused(fileName: String, details: String?)
    case timedOut(fileName: String)
    /// The order lists a purchase whose own change hasn't gone through.
    case orderNeedsAdditions

    var errorDescription: String? {
        switch self {
        case .cannotUpload:
            String(localized: "This connection can’t push files.")
        case let .fileMissing(fileName):
            String(localized: "“\(fileName)” isn’t on this Mac anymore. Choose the picture again.", comment: "kind:error · a promoted purchase's picture")
        case let .refused(fileName, details):
            details.map { String(localized: "App Store Connect couldn’t process “\(fileName)”: \($0)", comment: "kind:error") }
                ?? String(localized: "App Store Connect couldn’t process “\(fileName)”.", comment: "kind:error")
        case let .timedOut(fileName):
            String(
                localized: "Apple is still processing “\(fileName)”. Push again in a few minutes to finish.",
                comment: "kind:error · a promoted purchase's picture"
            )
        case .orderNeedsAdditions:
            String(
                localized: "A purchase in this order isn’t promoted yet. Push it first, then the order.",
                comment: "kind:error · promoted purchases' order"
            )
        }
    }
}
