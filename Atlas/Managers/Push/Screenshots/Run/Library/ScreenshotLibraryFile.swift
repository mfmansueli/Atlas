//
//  ScreenshotLibraryFile.swift
//  Atlas
//

import Foundation

/// A screenshot on its way to the App Asset Library.
struct ScreenshotLibraryFile: Hashable, Sendable {
    var data: Data
    /// Nil when nobody kept it: it's read from the file.
    var size: PixelSize?
    var fileName: String
    /// 0-based, for its name in the library.
    var slot: Int
    /// What Atlas recognizes it by later (`ScreenshotLibraryName`).
    var checksum: String
}
