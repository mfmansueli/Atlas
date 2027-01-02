//
//  ScreenshotsViewModel+DevicePreview.swift
//  Atlas
//

import CoreGraphics
import Foundation

// Preview for an app without an iPhone version (README-DS §31): the page
// of its own device, from what the Screenshots page already has.
extension ScreenshotsViewModel {
    /// The page's device; nil for an app with an iPhone or iPad version,
    /// whose Preview draws the iPhone page.
    var devicePagePlatform: DevicePagePlatform? {
        DevicePagePlatform(family: context.family, display: displayType)
    }

    /// The pages now and after the push. `changes` are the app's in Review
    /// & Push.
    func devicePreview(_ platform: DevicePagePlatform, locale: StoreLocale, changes: [PendingChange]) -> DevicePreview {
        let waiting = WaitingListingTexts(appID: app.id, content: storeContent, draft: versionContext(for: platform.display)?.next.local)
        return DevicePreview(
            own: deviceShots(platform, locale: locale),
            primary: deviceShots(platform, locale: context.primaryLocale),
            texts: DevicePageTexts(content: storeContent, locale: locale, appName: app.name),
            waiting: waiting.texts(in: changes, locale: locale, fields: DevicePageTexts.fields),
            hasOnlyNewCaption: hasOnlyNewCaption
        )
    }

    private func deviceShots(_ platform: DevicePagePlatform, locale: StoreLocale) -> DevicePreview.Shots {
        DevicePreview.Shots(
            live: live.set(locale: locale.code, displayType: platform.display)?.screenshots ?? [],
            cells: handPageItems(locale: locale.code, displayType: platform.display).map(\.cell)
        )
    }

    /// Whether the caption is all that changed since Atlas pushed a
    /// screenshot: the live image is still that push's, and neither the
    /// template nor its capture is newer than it.
    private func hasOnlyNewCaption(_ cell: ScreenshotCell) -> Bool {
        guard cell.state == .notPushed, cell.caption != nil, let live = cell.live,
              let pushed = document?.pushedRender(for: cell.key), pushed.checksum == live.checksum,
              let template = document?.history?.current, template.date <= pushed.date,
              let captured = cell.capture?.capture.importedAt
        else { return false }
        return captured <= pushed.date
    }

    /// A screenshot of the page at `pixelWidth`, without disturbing the
    /// page's own renders.
    func devicePageImage(_ source: CellImageSource, pixelWidth: Int) async -> CGImage? {
        switch source {
        case let .render(job): await renderQueue.largeImage(for: job, pixelWidth: pixelWidth)
        case let .live(shot): await renderQueue.largeLiveImage(shot, pixelWidth: pixelWidth)
        case let .hand(file): await renderQueue.largeHandImage(file, pixelWidth: pixelWidth)
        case .none: nil
        }
    }

    /// The Screenshots page's own thumbnail of it, until the larger one is
    /// here.
    func devicePageThumbnail(_ source: CellImageSource) -> CGImage? {
        switch source {
        case let .render(job): renderQueue.images[job.key]
        case let .live(shot): renderQueue.liveImages[shot.id]
        case let .hand(file): renderQueue.handImages[file.id]
        case .none: nil
        }
    }
}
