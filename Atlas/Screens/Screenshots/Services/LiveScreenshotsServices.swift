//
//  LiveScreenshotsServices.swift
//  Atlas
//

import AVFoundation
import CoreGraphics
import Foundation
import ImageIO

/// The real `ScreenshotsServices`: live sets from App Store Connect (one
/// request per locale for screenshots and one for App Previews, a few
/// locales at once), the document on this Mac, captures from its folder, renders
/// cached in Caches.
@MainActor
struct LiveScreenshotsServices: ScreenshotsServices {
    let client: AppStoreConnectClient
    var store: any ScreenshotsDocumentStore = FileScreenshotsDocumentStore()
    var capturesRoot: URL = FileScreenshotsDocumentStore.defaultRoot
    var fontLibrary = ScreenshotFontLibrary()
    /// The installed fonts and the ones uploaded before, registered now.
    var fonts = ScreenshotFontCatalog(uploaded: ScreenshotFontLibrary().registerAll())
    var translator: any ListingTranslator = AppleListingTranslator()
    var ratingLookup = StoreRatingLookup()
    var renderCacheDirectory: URL? = URL.cachesDirectory.appending(path: "Atlas/Renders", directoryHint: .isDirectory)
    var renderHoldCount: Int? { nil }
    var documentCenter: ScreenshotsDocumentCenter? { .shared }
    var autopilot: AutopilotCenter? { .shared }
    var appSupport: AppSupportCenter? { .shared }

    func document(for app: StoreApp, primaryLocale: StoreLocale) async throws -> ScreenshotsDocument {
        try store.load(appID: app.id) ?? .empty(primary: primaryLocale.code)
    }

    func save(_ document: ScreenshotsDocument, for app: StoreApp) async throws {
        try store.save(document, appID: app.id)
    }

    /// Each language's sets, then iPhone Duo's from the App Asset Library.
    /// When the library can't be read, the old type's sets stand; a push
    /// reads the library again before it changes anything.
    func liveScreenshots(for app: StoreApp, localizations: [StoreLocale: String]) async throws -> LiveScreenshots {
        var live = LiveScreenshots()
        let client = client
        async let library = client.libraryScreenshotSets(appID: app.id, displayType: .iPhoneDuo, localizations: localizations)
        let sets = try await ConcurrentReads.map(localizations.sorted { $0.key.code < $1.key.code }) { locale, id in
            async let screenshots = client.liveScreenshotSets(localizationID: id, locale: locale.code)
            async let previews = client.livePreviewSets(localizationID: id, locale: locale.code)
            return try await (screenshots: screenshots, previews: previews)
        }
        live.screenshotSets = sets.flatMap(\.screenshots)
        live.previewSets = sets.flatMap(\.previews)
        await live.useLibrarySets((try? library) ?? [])
        try Task.checkCancellation()
        return live
    }

    /// One request per language for its header and search placements; a
    /// language whose placements can't be read shows none.
    func liveArtwork(for _: StoreApp, localizations: [StoreLocale: String]) async throws -> LiveStoreArtworkSet {
        var artwork = LiveStoreArtworkSet()
        let client = client
        _ = try await ConcurrentReads.map(localizations.sorted { $0.key.code < $1.key.code }) { _, id in
            try Task.checkCancellation()
            return try? await client.liveStoreArtwork(localizationID: id)
        } arrived: { item, read in
            if let read { artwork.byLocale[item.key.code] = read }
        }
        return artwork
    }

    /// Imported captures are PNGs named by capture ID in the app's
    /// `Captures` folder.
    func captureImage(_ capture: ScreenshotCapture, for app: StoreApp, pixelWidth: Int) async -> CGImage? {
        let url = capturesRoot.appending(path: "\(app.id)/Captures/\(capture.id).png")
        return await Task.detached { Self.thumbnail(at: url, pixelWidth: pixelWidth) }.value
    }

    /// Reads a capture's text with Vision, at up to 2000 pixels wide, and
    /// measures how much of it is blank.
    func readText(of capture: ScreenshotCapture, for app: StoreApp, locale: StoreLocale, primary: StoreLocale) async -> CaptureTextReading? {
        guard let image = await captureImage(capture, for: app, pixelWidth: 2000) else { return nil }
        var reading = await CaptureTextReader.reading(of: image, language: locale.languageIdentifier, primary: primary.languageIdentifier)
            ?? CaptureTextReading(lines: [], readsLanguage: false)
        reading.blankShare = await Task.detached { CaptureBlankness.largestBlankShare(of: image) }.value
        return reading
    }

    /// Writes an Autopilot capture into the app's `Captures` folder, named
    /// by its checksum like an imported one.
    func storeCapture(_ data: Data, for app: StoreApp) async throws -> CaptureFile {
        let file = try Self.captureFile(for: data)
        let folder = capturesRoot.appending(path: "\(app.id)/Captures", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: folder.appending(path: "\(file.id).png"), options: .atomic)
        return file
    }

    /// Keeps a Simulator recording in the app's `Recordings` folder.
    func storeRecording(_ data: Data, for app: StoreApp) async throws -> RecordingFile {
        try await RecordingFileReader.store(data, in: capturesRoot.appending(path: "\(app.id)/Recordings", directoryHint: .isDirectory))
    }

    func recordingURL(_ fileID: String, for app: StoreApp) -> URL {
        capturesRoot.appending(path: "\(app.id)/Recordings/\(fileID).mov")
    }

    /// The header and search artwork and App Previews, in the app's `Extras`
    /// folder.
    func extrasFolder(for app: StoreApp) -> URL {
        capturesRoot.appending(path: "\(app.id)/Extras", directoryHint: .isDirectory)
    }

    /// Copies each file (or downloads each live screenshot at full size)
    /// into the app's `Captures` folder, named by its checksum.
    func importCaptures(_ items: [CaptureImportItem], for app: StoreApp) async throws -> [ScreenshotCapture] {
        let folder = capturesRoot.appending(path: "\(app.id)/Captures", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let date = Date.now
        var captures: [ScreenshotCapture] = []
        for item in items {
            let data = try await Self.data(of: item.candidate)
            let id = ScreenshotPNG.checksum(data)
            try data.write(to: folder.appending(path: "\(id).png"), options: .atomic)
            let size = ScreenshotPNG.image(data).map { PixelSize(width: $0.width, height: $0.height) }
            captures.append(item.capture(id: id, pixelSize: size, date: date))
        }
        return captures
    }

    private static func data(of candidate: CaptureCandidate) async throws -> Data {
        switch candidate.origin {
        case let .file(url):
            guard let data = await Task.detached(operation: { try? Data(contentsOf: url) }).value else {
                throw CaptureImportError.unreadable(candidate.path)
            }
            return data
        case let .live(shot):
            guard let url = shot.imageURL(width: shot.pixelSize?.width ?? 0),
                  let data = try? await RemoteImageCache.shared.data(for: url) else { throw CaptureImportError.unreadable(candidate.path) }
            return data
        }
    }

    /// Decoded once per launch through `RemoteImageCache`, so a preview
    /// shown again draws it in its first frame (`keptLiveImage`).
    func liveImage(_ screenshot: LiveScreenshot, pixelWidth: Int) async -> CGImage? {
        guard let url = screenshot.imageURL(width: pixelWidth) else { return nil }
        return await RemoteImageCache.shared.image(for: url)
    }

    func keptLiveImage(_ screenshot: LiveScreenshot, pixelWidth: Int) -> CGImage? {
        screenshot.imageURL(width: pixelWidth).flatMap { RemoteImageCache.shared.cachedImage(for: $0) }
    }

    /// The `previewImage` App Store Connect made, through
    /// `RemoteImageCache` like the screenshots.
    func livePreviewPoster(_ preview: LiveAppPreview, pixelWidth: Int) async -> CGImage? {
        guard let url = preview.posterURL(width: pixelWidth) else { return nil }
        return await RemoteImageCache.shared.image(for: url)
    }

    /// The movie's own length, read from `videoUrl` (only its header
    /// downloads); nil when there's no movie yet or it can't be read.
    func livePreviewSeconds(_ preview: LiveAppPreview) async -> Int? {
        guard let url = preview.videoURL, let duration = try? await AVURLAsset(url: url).load(.duration) else { return nil }
        let seconds = duration.seconds
        return seconds.isFinite && seconds > 0 ? Int(seconds.rounded()) : nil
    }

    func uploadFont(from url: URL) async throws -> String {
        try fontLibrary.upload(url)
    }

    /// What the App Store shows on the app's page in each country.
    func storeRatings(for app: StoreApp, countries: Set<String>) async -> StoreRatings {
        await ratingLookup.ratings(appID: app.id, countries: countries)
    }

    /// The newest 5-star reviews in each country's storefront, the ones a
    /// screenshot can quote. A country that can't be read stays unread.
    func storeReviews(for app: StoreApp, countries: Set<String>) async -> StoreReviews {
        var reviews = StoreReviews.none
        let client = client
        let countries = countries.sorted().compactMap { country in
            TerritoryCatalog.standard.territory(alpha2: country).map { (country: country, territoryID: $0.id) }
        }
        let read = await (try? ConcurrentReads.map(countries) { item in
            try? await client.fiveStarReviews(appID: app.id, territory: item.territoryID)
        }) ?? []
        for (country, found) in zip(countries.map(\.country), read) {
            guard let found else { continue }
            let quotes = found.compactMap { resource -> StoreQuote? in
                let text = (resource.attributes.body ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let name = (resource.attributes.reviewerNickname ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                guard resource.attributes.rating == 5, !text.isEmpty else { return nil }
                return StoreQuote(text: text, name: name, country: country.uppercased())
            }
            reviews.record(StoreReviews.pick(quotes), inCountry: country)
        }
        return reviews
    }

    func otherDisplayTypeNotes(for _: StoreApp) -> [ScreenshotDisplayType: String] {
        let note = String(localized: "Templates make only iPhone and iPad screenshots. These stay as they are.")
        let mac = String(localized: "No macOS version: the Mac App Store shows the iPad screenshots.")
        return [.mac: mac, .watch: note, .appleTV: note, .visionPro: note]
    }

    private nonisolated static func thumbnail(at url: URL, pixelWidth: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: pixelWidth * 3,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
