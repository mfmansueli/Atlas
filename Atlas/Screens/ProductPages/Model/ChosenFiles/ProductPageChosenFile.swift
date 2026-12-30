//
//  ProductPageChosenFile.swift
//  Atlas
//

import Foundation

/// One image picked with Choose Files… for a page's own screenshots, as
/// read from disk: its name, its bytes and its size in pixels (nil when it
/// isn't an image Atlas can read).
struct ProductPageChosenFile: Hashable, Sendable {
    let fileName: String
    let data: Data
    let pixelSize: PixelSize?

    /// Apple refuses a PNG with an alpha channel; a JPEG has none
    /// (`ScreenshotPNG.hasAlpha` reads the PNG's header, so it says yes to
    /// anything else).
    var hasTransparency: Bool {
        data.starts(with: [0x89, 0x50, 0x4E, 0x47]) && ScreenshotPNG.hasAlpha(data)
    }
}
