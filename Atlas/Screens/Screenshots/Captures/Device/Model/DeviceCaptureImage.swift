//
//  DeviceCaptureImage.swift
//  Atlas
//

import CoreGraphics
import Foundation
import ImageIO

/// A chosen capture's picture, decoded small off the main actor: a 3840 ×
/// 2160 capture is never drawn whole in a row.
enum DeviceCaptureImage {
    static func decode(_ data: Data, maxPixel: Int) async -> CGImage? {
        await Task.detached(priority: .userInitiated) {
            guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: maxPixel,
                kCGImageSourceCreateThumbnailWithTransform: true,
            ]
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }.value
    }
}
