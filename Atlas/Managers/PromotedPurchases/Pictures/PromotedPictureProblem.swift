//
//  PromotedPictureProblem.swift
//  Atlas
//

import Foundation

/// Why a file can't be a promoted purchase's picture. Each says how to fix
/// it.
enum PromotedPictureProblem: LocalizedError, Hashable, Sendable {
    /// Not a PNG or JPEG Atlas can read.
    case notAnImage(fileName: String)
    case wrongSize(PixelSize)
    case transparency
    case roundedCorners
    /// CMYK or another kind of colour the App Store doesn't show.
    case notRGB

    var errorDescription: String? {
        switch self {
        case let .notAnImage(fileName):
            String(localized: "“\(fileName)” isn’t a JPG or PNG. Choose one of those.", comment: "kind:error · a promoted purchase's picture")
        case let .wrongSize(size):
            // Pixel counts as plain digits, never grouped ("1024 × 1024").
            String(
                localized: "It’s \(String(size.width)) × \(String(size.height)). Apple takes 1024 × 1024.",
                comment: "kind:error · a promoted purchase's picture"
            )
        case .transparency:
            String(localized: "It has transparent parts. Fill the whole square.", comment: "kind:error · a promoted purchase's picture")
        case .roundedCorners:
            String(localized: "Its corners are rounded. Send the full square: the App Store rounds it.", comment: "kind:error · a promoted purchase's picture")
        case .notRGB:
            String(localized: "Its colors are for print. Save it in RGB.", comment: "kind:error · a promoted purchase's picture")
        }
    }
}
