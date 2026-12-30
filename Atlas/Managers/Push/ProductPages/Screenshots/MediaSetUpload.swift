//
//  MediaSetUpload.swift
//  Atlas
//

import Foundation

/// A file of a set's push, read from this Mac: its bytes and their MD5,
/// which says whether Apple already has it.
struct MediaSetUpload: Sendable {
    var file: ProductPageScreenshotsPush.File
    var data: Data
    var checksum: String

    init(file: ProductPageScreenshotsPush.File, data: Data) {
        self.file = file
        self.data = data
        checksum = ScreenshotPNG.checksum(data)
    }
}
