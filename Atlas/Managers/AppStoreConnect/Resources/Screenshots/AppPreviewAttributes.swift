//
//  AppPreviewAttributes.swift
//  Atlas
//

import Foundation

/// An `appPreviews` resource's attributes. App Store Connect doesn't say
/// how long a preview is: the length is read from `videoUrl`'s movie.
struct AppPreviewAttributes: Decodable, Sendable {
    var fileName: String?
    var fileSize: Int?
    /// MD5 of the uploaded file.
    var sourceFileChecksum: String?
    /// The poster frame, e.g. "00:00:05:00".
    var previewFrameTimeCode: String?
    var mimeType: String?
    /// Where the processed movie streams from, once Apple has made it.
    var videoUrl: String?
    /// The poster frame as an image, once Apple has made it.
    var previewFrameImage: PreviewFrameImage?
    /// The poster before `previewFrameImage`: deprecated in API 3.7.
    var previewImage: AppScreenshotAttributes.ImageAsset?
    /// Where Apple's processing of the video is.
    var videoDeliveryState: ScreenshotDeliveryState?
    /// The same before `videoDeliveryState`: deprecated for videos.
    var assetDeliveryState: ScreenshotDeliveryState?

    struct PreviewFrameImage: Decodable, Sendable {
        var image: AppScreenshotAttributes.ImageAsset?
    }

    var posterImage: AppScreenshotAttributes.ImageAsset? { previewFrameImage?.image ?? previewImage }

    var deliveryState: ScreenshotDeliveryState? { videoDeliveryState ?? assetDeliveryState }
}
