//
//  DebugOldDuoSet.swift
//  Atlas
//

#if DEBUG
import CoreGraphics
import Foundation

/// German's iPhone Duo screenshots still in a set of the old type, with
/// the second one replaced by a file: Review & Push says the set moves to
/// the App Asset Library.
@MainActor
enum DebugOldDuoSet {
    private nonisolated static let locale = "de-DE"
    private nonisolated static let count = 4

    /// The sample's live sets and German's old iPhone Duo set.
    static var live: LiveScreenshots {
        var live = ScreenshotsSampleDocuments.live
        live.screenshotSets.append(set)
        return live
    }

    /// Only German is localized, so its set is the one that changes.
    static var services: SampleScreenshotsServices {
        let services = SampleScreenshotsServices()
        guard let file = replacement(fonts: services.fonts, folder: services.handFiles) else { return services }
        let set = set
        services.documentChange = { document in
            document.scope.setLocalized([locale])
            var hand = ScreenshotHandSet.starting(locale: locale, displayType: .iPhoneDuo, bases: set.screenshots.map {
                .live(id: $0.id, fileName: $0.fileName, checksum: $0.checksum)
            })
            hand.replace(position: 1, with: file)
            document.setHandSet(hand, locale: locale, displayType: .iPhoneDuo)
        }
        return services
    }

    private static var set: LiveScreenshotSet {
        let display = ScreenshotDisplayType.iPhoneDuo
        let shots = (0..<count).map { slot in
            LiveScreenshot(id: "live|\(locale)|\(display.rawValue)|\(slot)", fileName: "Duo \(slot + 1).png", checksum: "duo-\(slot)")
        }
        return LiveScreenshotSet(id: "set|\(locale)|\(display.rawValue)", locale: locale, displayType: display, screenshots: shots)
    }

    private static func replacement(fonts: ScreenshotFontCatalog, folder: ScreenshotHandFilesFolder) -> ScreenshotHandFile? {
        guard let image = DebugScreenshotImages(fonts: fonts).liveImage(id: "live|\(locale)|\(ScreenshotDisplayType.iPhoneDuo.rawValue)|4", pixelWidth: 600),
              let data = ScreenshotPNG.data(image) else { return nil }
        return try? folder.save(
            data, fileName: "Wochenrückblick.png", pixelSize: ScreenshotDisplayType.iPhoneDuo.portraitPixelSize, appID: DebugFixtures.AppID.lumen
        )
    }
}
#endif
