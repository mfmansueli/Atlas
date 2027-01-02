//
//  SamplePushingScreenshotsServices.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// The Sample App's Screenshots: Lumen's made-up set, with a made-up App
/// Store Connect behind it that takes what's pushed, and its page test.
@MainActor
final class SamplePushingScreenshotsServices: ScreenshotsServices, ScreenshotPushProviding, PageTestProviding {
    private let base: SampleScreenshotsServices
    private let push: SampleScreenshotPushServices
    let pageTests: any PageTestServices

    init(base: SampleScreenshotsServices, push: SampleScreenshotPushServices, pageTests: any PageTestServices) {
        self.base = base
        self.push = push
        self.pageTests = pageTests
    }

    /// A scene's setup, when it has one.
    var opening: ScreenshotsSampleOpening? { base.opening }

    var pushing: any ScreenshotPushServices { push }
    var fonts: ScreenshotFontCatalog { base.fonts }
    var translator: any ListingTranslator { base.translator }
    var renderCacheDirectory: URL? { base.renderCacheDirectory }
    var renderHoldCount: Int? { base.renderHoldCount }
    var documentCenter: ScreenshotsDocumentCenter? { base.documentCenter }
    var initialTab: ScreenshotsTab { base.initialTab }
    var opensLanguagePage: Bool { base.opensLanguagePage }

    func document(for app: StoreApp, primaryLocale: StoreLocale) async throws -> ScreenshotsDocument {
        try await base.document(for: app, primaryLocale: primaryLocale)
    }

    func save(_ document: ScreenshotsDocument, for app: StoreApp) async throws {
        try await base.save(document, for: app)
    }

    func liveScreenshots(for app: StoreApp, localizations: [StoreLocale: String]) async throws -> LiveScreenshots {
        let live = try await base.liveScreenshots(for: app, localizations: localizations)
        return app.id == SampleApps.AppID.lumen ? push.transport.live(previews: live.previewSets) : live
    }

    func captureImage(_ capture: ScreenshotCapture, for app: StoreApp, pixelWidth: Int) async -> CGImage? {
        await base.captureImage(capture, for: app, pixelWidth: pixelWidth)
    }

    func readText(of capture: ScreenshotCapture, for app: StoreApp, locale: StoreLocale, primary: StoreLocale) async -> CaptureTextReading? {
        await base.readText(of: capture, for: app, locale: locale, primary: primary)
    }

    func liveImage(_ screenshot: LiveScreenshot, pixelWidth: Int) async -> CGImage? {
        if let data = push.transport.data(forScreenshot: screenshot.id) { return ScreenshotPNG.image(data) }
        return await base.liveImage(screenshot, pixelWidth: pixelWidth)
    }

    func livePreviewPoster(_ preview: LiveAppPreview, pixelWidth: Int) async -> CGImage? {
        await base.livePreviewPoster(preview, pixelWidth: pixelWidth)
    }

    func liveArtwork(for app: StoreApp, localizations: [StoreLocale: String]) async throws -> LiveStoreArtworkSet {
        try await base.liveArtwork(for: app, localizations: localizations)
    }

    func liveArtworkImage(_ image: LiveArtworkImage, pixelWidth: Int) async -> CGImage? {
        await base.liveArtworkImage(image, pixelWidth: pixelWidth)
    }

    func otherDisplayTypeNotes(for app: StoreApp) -> [ScreenshotDisplayType: String] {
        base.otherDisplayTypeNotes(for: app)
    }

    func uploadFont(from url: URL) async throws -> String {
        try await base.uploadFont(from: url)
    }

    func storeRatings(for app: StoreApp, countries: Set<String>) async -> StoreRatings {
        await base.storeRatings(for: app, countries: countries)
    }

    func storeReviews(for app: StoreApp, countries: Set<String>) async -> StoreReviews {
        await base.storeReviews(for: app, countries: countries)
    }
}
