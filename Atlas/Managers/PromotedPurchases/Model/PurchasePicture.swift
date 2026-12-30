//
//  PurchasePicture.swift
//  Atlas
//

import Foundation

/// A picture of a purchase's version in App Store Connect: the 1024 × 1024
/// one the App Store shows with a promoted purchase.
struct PurchasePicture: Identifiable, Hashable, Sendable {
    var id: String
    var fileName: String?
    var byteCount: Int?
    /// The same for the same upload, when Apple gives it.
    var assetToken: String?
    /// Apple's address with `{w}`, `{h}` and `{f}` to fill in; nil until
    /// it's processed.
    var templateURL: String?
    /// `COMPLETE`, `FAILED`, …
    var delivery: String?

    /// Apple couldn't use the file, so it isn't the version's picture.
    var hasFailed: Bool { delivery == "FAILED" }
    /// Reserved but never uploaded: a push that stopped half way.
    var isUnfinished: Bool { delivery == "AWAITING_UPLOAD" }

    /// The picture at `side` pixels.
    func url(side: Int) -> URL? {
        templateURL.flatMap { template in
            URL(string: template
                .replacingOccurrences(of: "{w}", with: String(side))
                .replacingOccurrences(of: "{h}", with: String(side))
                .replacingOccurrences(of: "{c}", with: "bb")
                .replacingOccurrences(of: "{f}", with: "png"))
        }
    }

    /// Whether both are the same upload. A new version starts with copies of
    /// the last one's pictures, under IDs of their own.
    func isSame(as other: PurchasePicture) -> Bool {
        if id == other.id { return true }
        if let assetToken, let token = other.assetToken { return assetToken == token }
        if let templateURL, let template = other.templateURL { return templateURL == template }
        return fileName != nil && fileName == other.fileName && byteCount == other.byteCount
    }
}
