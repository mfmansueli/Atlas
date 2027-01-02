//
//  ScreenshotRestoredShots.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// The kept screenshots a queued restore puts back, as the Screenshots page
/// shows them: like files added by hand that aren't pushed yet, whose images
/// are in the backup.
@MainActor
final class ScreenshotRestoredShots {
    private let appID: StoreApp.ID
    private let services: (any ScreenshotPushServices)?
    private var images: [ScreenshotHandFile.ID: ScreenshotBackupImage] = [:]
    /// What the page was last built with, to tell when it's out of date.
    private var shown = ScreenshotPushState()

    init(appID: StoreApp.ID, services: any ScreenshotsServices) {
        self.appID = appID
        self.services = (services as? any ScreenshotPushProviding)?.pushing
    }

    /// Whether a restore was queued, dropped or pushed since the page was
    /// built.
    var isOutOfDate: Bool {
        let state = state
        return state.restores != shown.restores || state.keptRestores != shown.keptRestores
    }

    /// Whether `locale`'s screenshots on a device wait for a restore.
    func isRestoring(_ locale: String, on display: ScreenshotDisplayType) -> Bool {
        shown.isRestoring(locale, on: display)
    }

    /// Whether any language's do.
    func isRestoring(on display: ScreenshotDisplayType) -> Bool {
        shown.restores.contains { shown.isRestoring($0.locale, on: display) }
    }

    func isRestored(_ file: ScreenshotHandFile) -> Bool { images[file.id] != nil }

    /// `document` with what the queued restores leave in place of the sets
    /// they're about. Only to show: it's never saved.
    func showing(in document: ScreenshotsDocument, live: LiveScreenshots, context: ScreenshotsContext, locales: [StoreLocale]) -> ScreenshotsDocument {
        shown = state
        guard !shown.restores.isEmpty else {
            images = [:]
            return document
        }
        let input = ScreenshotPlanInput(appID: appID, appName: "", document: document, live: live, context: context, locales: locales, state: shown)
        let rows = ScreenshotRestoredRows(input)
        images = rows.images
        return rows.document
    }

    /// The kept file's image; nil for any other file.
    func image(for file: ScreenshotHandFile, pixelWidth: Int) async -> CGImage? {
        guard let data = data(for: file) else { return nil }
        let size = file.pixelSize
        let longSide = size.width > 0 ? pixelWidth * max(size.width, size.height) / size.width : pixelWidth
        return await Task.detached(priority: .userInitiated) { ScreenshotThumbnailer.thumbnail(data, maxPixelSize: longSide) }.value
    }

    func data(for file: ScreenshotHandFile) -> Data? {
        guard let image = images[file.id] else { return nil }
        return try? services?.backups.data(for: image, appID: appID)
    }

    private var state: ScreenshotPushState { services?.state.state(appID: appID) ?? ScreenshotPushState() }
}
