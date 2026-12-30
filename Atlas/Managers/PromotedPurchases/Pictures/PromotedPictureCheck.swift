//
//  PromotedPictureCheck.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// Whether Apple takes a file as a promoted purchase's picture, checked as
/// soon as it's chosen: a JPG or PNG, exactly 1024 × 1024, in RGB, without
/// transparency or rounded corners.
enum PromotedPictureCheck {
    static let side = 1024

    /// The bytes to keep: the file's own, or without an alpha channel
    /// nothing in it uses. Throws `PromotedPictureProblem`.
    static func checked(_ data: Data, fileName: String) throws -> (data: Data, isPNG: Bool) {
        let file = ScreenshotHandChosenFile(fileName: fileName, data: data)
        guard let size = file.pixelSize, let image = ScreenshotPNG.image(data) else {
            throw PromotedPictureProblem.notAnImage(fileName: fileName)
        }
        guard size.width == side, size.height == side else { throw PromotedPictureProblem.wrongSize(size) }
        if let model = image.colorSpace?.model, ![.rgb, .indexed, .monochrome].contains(model) { throw PromotedPictureProblem.notRGB }
        guard let pixels = PicturePixels(image) else { throw PromotedPictureProblem.notAnImage(fileName: fileName) }
        guard pixels.isOpaque else { throw PromotedPictureProblem.transparency }
        guard !pixels.hasRoundedCorners else { throw PromotedPictureProblem.roundedCorners }
        guard file.hasTransparency else { return (data, file.isPNG) }
        // Every pixel is solid, so the channel can go without changing it.
        guard let flat = flattened(image).flatMap(ScreenshotPNG.data) else { throw PromotedPictureProblem.transparency }
        return (flat, true)
    }

    /// The image without an alpha channel.
    static func flattened(_ image: CGImage) -> CGImage? {
        let space = image.colorSpace.flatMap { $0.model == .rgb ? $0 : nil } ?? CGColorSpace(name: CGColorSpace.sRGB)
        guard let space, let context = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context.makeImage()
    }
}
