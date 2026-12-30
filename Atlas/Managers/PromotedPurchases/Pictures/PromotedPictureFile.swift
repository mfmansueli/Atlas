//
//  PromotedPictureFile.swift
//  Atlas
//

import Foundation

/// The picture of a promoted purchase kept on this Mac
/// (`PromotedPictureFolder`) until the push uploads these exact bytes. It
/// passed `PromotedPictureCheck`: 1024 × 1024, JPG or PNG.
struct PromotedPictureFile: Codable, Hashable, Sendable, Identifiable {
    var id: String
    /// The name it had, and the name App Store Connect gets.
    var fileName: String
    /// The bytes' MD5: the same picture chosen again is the same change.
    var checksum: String
    var byteCount: Int

    /// `png` or `jpg`: the extension the kept copy has.
    var pathExtension: String {
        let ext = (fileName as NSString).pathExtension.lowercased()
        return ext == "jpeg" || ext == "jpg" ? "jpg" : "png"
    }
}
