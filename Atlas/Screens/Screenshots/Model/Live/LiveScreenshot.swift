//
//  LiveScreenshot.swift
//  Atlas
//

import Foundation

/// One screenshot in a live set in App Store Connect.
struct LiveScreenshot: Codable, Hashable, Sendable, Identifiable {
    var id: String
    var fileName: String
    /// `sourceFileChecksum`: the MD5 of the uploaded file. Atlas
    /// matches it against what it pushed to know a cell is live.
    var checksum: String?
    var pixelSize: PixelSize?
    /// The image URL with `{w}`, `{h}` and `{f}` placeholders.
    var imageURLTemplate: String?
    /// `assetDeliveryState`: still processing, failed or done; nil when
    /// App Store Connect didn't say.
    var deliveryState: ScreenshotDeliveryState?
    /// Set when it's in the App Asset Library; nil for one in a set.
    var placement: ScreenshotPlacement?

    /// Why there's no image to read, when there isn't one: it's still
    /// processing, or there's none at all (its upload never finished or
    /// Apple couldn't process it).
    var missingImage: LiveScreenshotImageError? {
        guard imageURL(width: pixelSize?.width ?? 1) == nil else { return nil }
        return deliveryState?.state == "UPLOAD_COMPLETE" ? .stillProcessing : .noImage
    }

    /// The image at `width` pixels wide as PNG, when App Store Connect
    /// gave a URL template.
    func imageURL(width: Int) -> URL? {
        guard let imageURLTemplate, let pixelSize, pixelSize.width > 0 else { return nil }
        let height = Int((Double(width) * Double(pixelSize.height) / Double(pixelSize.width)).rounded())
        let text = imageURLTemplate
            .replacingOccurrences(of: "{w}", with: "\(width)")
            .replacingOccurrences(of: "{h}", with: "\(height)")
            .replacingOccurrences(of: "{f}", with: "png")
        return URL(string: text)
    }
}
