//
//  LiveScreenshotsServicesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The live screenshot and App Preview sets read from canned App Store
/// Connect pages; nothing reaches Apple.
@MainActor
@Suite("LiveScreenshotsServices")
struct LiveScreenshotsServicesTests {
    private typealias Canned = ScreenshotsCannedResponses

    private let app = StoreApp(id: "0450000001", name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")

    private func services(_ transport: FakeHTTPTransport) -> LiveScreenshotsServices {
        LiveScreenshotsServices(
            client: AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport),
            store: InMemoryScreenshotsDocumentStore(),
            renderCacheDirectory: nil
        )
    }

    /// The App Asset Library is read beside the sets, whatever the order: it
    /// has nothing of iPhone Duo here (`ScreenshotLibraryReadingTests`).
    /// So are the App Previews, none unless `routes` has some: `responses`
    /// answers the screenshots.
    private static func transport(
        _ responses: [CannedHTTPResponse], routes: [(text: String, response: CannedHTTPResponse)] = []
    ) -> FakeHTTPTransport {
        FakeHTTPTransport(responses, routes: [(text: "appAssetLibraryRefData", response: Canned.page([]))] + routes + [
            (text: "appPreviewSets", response: Canned.page([])),
        ])
    }

    /// What was read of the version's languages.
    private func reads(_ transport: FakeHTTPTransport) -> [URLRequest] {
        transport.requests.filter { $0.url?.path().contains("appAssetLibraryRefData") == false }
    }

    @Test func setsAreReadPerLocaleWithTheirScreenshotsInOrder() async throws {
        // The languages are read at the same time: answered by address.
        let german = Canned.page(
            [
                Canned.screenshotSet("de-iphone", displayType: "APP_IPHONE_67", screenshots: ["d2", "d1"]),
                Canned.screenshotSet("de-small", displayType: "APP_IPHONE_61", screenshots: ["d3"]),
            ],
            included: [Canned.screenshot("d1", fileName: "one.png", checksum: "c1"), Canned.screenshot("d2", fileName: "two.png", checksum: "c2")]
        )
        let english = Canned.page(
            [Canned.screenshotSet("en-ipad", displayType: "APP_IPAD_PRO_3GEN_129", screenshots: ["e1"])],
            included: [Canned.screenshot("e1", fileName: "ipad.png", checksum: "c3")]
        )
        let englishPreviews = Canned.page(
            [Canned.previewSet("en-previews", previewType: "IPHONE_67", previews: ["p1"])],
            included: [Canned.preview("p1", timeCode: "00:00:05:00")]
        )
        let transport = Self.transport([], routes: [
            (text: "vl-de/appScreenshotSets", response: german),
            (text: "vl-de/appPreviewSets", response: Canned.page([])),
            (text: "vl-en/appScreenshotSets", response: english),
            (text: "vl-en/appPreviewSets", response: englishPreviews),
        ])
        let live = try await services(transport).liveScreenshots(for: app, localizations: [.englishUS: "vl-en", .german: "vl-de"])

        #expect(reads(transport).compactMap { $0.url?.path() }.sorted() == [
            "/v1/appStoreVersionLocalizations/vl-de/appPreviewSets",
            "/v1/appStoreVersionLocalizations/vl-de/appScreenshotSets",
            "/v1/appStoreVersionLocalizations/vl-en/appPreviewSets",
            "/v1/appStoreVersionLocalizations/vl-en/appScreenshotSets",
        ])
        let germanSet = try #require(live.set(locale: "de-DE", displayType: .iPhone))
        #expect(germanSet.screenshots.map(\.id) == ["d2", "d1"])
        #expect(germanSet.screenshots.first?.checksum == "c2")
        #expect(live.screenshotSets.count == 2)
        #expect(live.set(locale: "en-US", displayType: .iPad)?.screenshots.first?.pixelSize == PixelSize(width: 1320, height: 2868))
        let previews = try #require(live.previews(locale: "en-US", displayType: .iPhone))
        #expect(previews.previewCount == 1)
        #expect(previews.posterFrameTimeCode == "00:00:05:00")
        #expect(previews.durationTitle == nil)
    }

    /// Apple Watch has a set per size: each is read, with its type.
    @Test func everyAppleWatchSizeIsRead() async throws {
        let sets = Canned.page([
            Canned.screenshotSet("series10", displayType: "APP_WATCH_SERIES_10", screenshots: ["w1"]),
            Canned.screenshotSet("phone", displayType: "APP_IPHONE_67", screenshots: ["p1"]),
        ], included: [Canned.screenshot("w1", fileName: "w.png", checksum: "c1"), Canned.screenshot("p1", fileName: "p.png", checksum: "c2")])
        let transport = Self.transport([sets])
        let live = try await services(transport).liveScreenshots(for: app, localizations: [.englishUS: "vl-en"])
        let watch = try #require(live.set(locale: "en-US", displayType: .watch))
        #expect(watch.id == "series10")
        #expect(watch.watchType == .series10)
        #expect(watch.screenshots.map(\.id) == ["w1"])
        #expect(live.set(locale: "en-US", displayType: .iPhone)?.watchType == nil)
    }

    @Test func theScreenshotRequestIncludesTheScreenshots() async throws {
        let transport = Self.transport([Canned.page([])])
        _ = try await services(transport).liveScreenshots(for: app, localizations: [.englishUS: "vl-en"])
        let request = reads(transport).first { $0.url?.path().hasSuffix("appScreenshotSets") == true }
        let query = request?.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        #expect(query.contains(URLQueryItem(name: "include", value: "appScreenshots")))
    }

    @Test func eachScreenshotSaysWhereItsUploadIs() async throws {
        let transport = Self.transport([
            Canned.page(
                [Canned.screenshotSet("en-iphone", displayType: "APP_IPHONE_67", screenshots: ["e1", "e2", "e3"])],
                included: [
                    Canned.screenshot("e1", fileName: "one.png", checksum: "c1"),
                    Canned.screenshot("e2", deliveryState: "UPLOAD_COMPLETE"),
                    Canned.screenshot("e3", deliveryState: "FAILED"),
                ]
            ),
        ])
        let live = try await services(transport).liveScreenshots(for: app, localizations: [.englishUS: "vl-en"])

        let request = reads(transport).first { $0.url?.path().hasSuffix("appScreenshotSets") == true }
        let query = request?.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        #expect(query.first { $0.name == "fields[appScreenshots]" }?.value?.contains("assetDeliveryState") == true)
        let shots = try #require(live.set(locale: "en-US", displayType: .iPhone)?.screenshots)
        #expect(shots.map(\.missingImage) == [nil, .stillProcessing, .noImage])
        #expect(shots[2].deliveryState?.isFailed == true)
    }

    @Test func pagesAreFollowed() async throws {
        let transport = Self.transport([
            Canned.page(
                [Canned.screenshotSet("one", displayType: "APP_IPHONE_67", screenshots: [])],
                next: "https://api.appstoreconnect.apple.com/v1/appStoreVersionLocalizations/vl-en/appScreenshotSets?cursor=2"
            ),
            Canned.page([Canned.screenshotSet("two", displayType: "APP_IPAD_PRO_3GEN_129", screenshots: [])]),
        ])
        let live = try await services(transport).liveScreenshots(for: app, localizations: [.englishUS: "vl-en"])
        #expect(live.screenshotSets.map(\.id) == ["one", "two"])
        #expect(reads(transport).count == 3)
    }

    @Test func aRateLimitIsReported() async {
        let transport = Self.transport([CannedHTTPResponse(statusCode: 429, body: "{}")])
        await #expect(throws: AppStoreConnectError.rateLimited) {
            try await services(transport).liveScreenshots(for: app, localizations: [.englishUS: "vl-en"])
        }
    }

    @Test func liveImageURLsFillTheTemplate() {
        let shot = LiveScreenshot(
            id: "s", fileName: "a.png", checksum: nil, pixelSize: PixelSize(width: 1320, height: 2868),
            imageURLTemplate: "https://example.invalid/s/{w}x{h}bb.{f}"
        )
        #expect(shot.imageURL(width: 184)?.absoluteString == "https://example.invalid/s/184x400bb.png")
    }

    @Test func theDocumentStartsEmptyAndIsSaved() async throws {
        let services = services(FakeHTTPTransport([]))
        let empty = try await services.document(for: app, primaryLocale: .englishUS)
        #expect(empty.template == nil)
        #expect(empty.scope.primary == "en-US")
        var document = empty
        document.scope.set("de-DE", included: true)
        try await services.save(document, for: app)
        #expect(try await services.document(for: app, primaryLocale: .englishUS).scope.contains("de-DE"))
    }
}
