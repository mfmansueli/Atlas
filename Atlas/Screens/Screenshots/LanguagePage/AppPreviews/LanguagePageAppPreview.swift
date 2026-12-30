//
//  LanguagePageAppPreview.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// One App Preview at the start of the language page's row, as the App
/// Store plays it before the screenshots: a live one (its poster frame and
/// movie from App Store Connect), or a video waiting in Review & Push in
/// its place. Clicking it plays it.
struct LanguagePageAppPreview: Identifiable, Hashable {
    let id: String
    /// 0-based, among the set's App Previews.
    let position: Int
    let count: Int
    let locale: String
    let displayType: ScreenshotDisplayType
    /// "Lumen-de.mov"; empty when App Store Connect doesn't say.
    let fileName: String
    /// The live App Preview shown here; nil for a file not pushed yet, and
    /// in sets read before Atlas kept each preview.
    let live: LiveAppPreview?
    /// The video on this Mac that the push uploads here.
    let fileURL: URL?
    /// Height ÷ width, before the poster frame says.
    let aspect: CGFloat
    /// Where it is once nothing of it waits for a push.
    var place = ScreenshotsPlace.onAppStore

    /// A video waiting in Review & Push, not on the App Store yet.
    var isPending: Bool { fileURL != nil }

    /// What plays: the file on this Mac, else the movie App Store Connect
    /// streams; nil until Apple has processed it.
    var movieURL: URL? { fileURL ?? live?.videoURL }

    /// "On the App Store", "Not pushed", "Sent" or "Apple is processing it":
    /// where it's already said that it's an App Preview.
    var stateText: String {
        isPending ? stateTitle : live?.processingTitle ?? place.title
    }

    /// The live video Apple refused after its upload: it needs another file.
    var isRefused: Bool { !isPending && live?.isRefused == true }

    /// "On the App Store", "Not pushed", "App Preview · Sent" or "Apple is
    /// processing it", under the tile like a screenshot's.
    var stateTitle: String {
        if isPending { return String(localized: "Not pushed", comment: "kind:pill") }
        if let processing = live?.processingTitle { return processing }
        if place == .sent, SampleStage.isOpen { return SampleText.appPreviewSubmitted }
        return place == .sent
            ? String(localized: "App Preview · Sent", comment: "kind:badge · an App Preview that went to Apple with the version")
            : place.title
    }

    /// The tile as the App Store preview's poster tile draws it.
    func slot(poster: ImageLoadPhase, seconds: Int?) -> PreviewAppPreviewSlot {
        PreviewAppPreviewSlot(
            id: id, preview: live, locale: locale, displayType: displayType, aspect: aspect, poster: poster, seconds: seconds
        )
    }

    /// Its size for the player: the poster frame's, else one at its shape.
    var pixelSize: PixelSize {
        if let size = live?.posterPixelSize, size.width > 0, size.height > 0 { return size }
        return PixelSize(width: 1000, height: Int((1000 * aspect).rounded()))
    }

    /// The App Preview as the player takes it: its length is read from the
    /// movie.
    var playerFile: ExtrasPreviewFile {
        ExtrasPreviewFile(
            displayType: displayType, locale: locale, recordedLocale: locale, fileID: id, seconds: 0, pixelSize: pixelSize,
            byteCount: 0, posterSeconds: 0, problems: []
        )
    }
}
