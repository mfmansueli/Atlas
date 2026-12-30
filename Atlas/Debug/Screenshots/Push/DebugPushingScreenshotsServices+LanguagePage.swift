//
//  DebugPushingScreenshotsServices+LanguagePage.swift
//  Atlas
//

#if DEBUG
import CoreGraphics
import Foundation

/// The language page's DEBUG data through the push wrapper, so a scene can
/// open the page (header and search artwork, App Preview posters, its
/// opening steps) and still show what it queued in Review & Push.
extension DebugPushingScreenshotsServices {
    func liveArtwork(for app: StoreApp, localizations: [StoreLocale: String]) async throws -> LiveStoreArtworkSet {
        try await base.liveArtwork(for: app, localizations: localizations)
    }

    func liveArtworkImage(_ image: LiveArtworkImage, pixelWidth: Int) async -> CGImage? {
        await base.liveArtworkImage(image, pixelWidth: pixelWidth)
    }

    func keptLiveArtworkImage(_ image: LiveArtworkImage, pixelWidth: Int) -> CGImage? {
        base.keptLiveArtworkImage(image, pixelWidth: pixelWidth)
    }

    func livePreviewPoster(_ preview: LiveAppPreview, pixelWidth: Int) async -> CGImage? {
        await base.livePreviewPoster(preview, pixelWidth: pixelWidth)
    }

    /// The scene's opening steps, read through the wrapper.
    var opening: ScreenshotsSampleOpening? { base.opening }
}
#endif
