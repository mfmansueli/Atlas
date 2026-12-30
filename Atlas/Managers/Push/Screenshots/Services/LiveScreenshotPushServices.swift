//
//  LiveScreenshotPushServices.swift
//  Atlas
//

import Foundation

/// The real `ScreenshotPushServices`: requests through the API client,
/// replaced screenshots kept in Application Support, the version from the
/// Store Page's loader.
@MainActor
struct LiveScreenshotPushServices: ScreenshotPushServices {
    let client: AppStoreConnectClient
    var backups: any ScreenshotBackupStore = FileScreenshotBackupStore()
    /// Where a replaced screenshot's image is read before it's kept: one
    /// already seen in Atlas comes without a download.
    var images = RemoteImageCache.shared
    var state: any ScreenshotPushStateStore = FileScreenshotPushStateStore()

    var uploads: any ScreenshotUploadTransport { client }

    func context(for app: StoreApp) async throws -> ScreenshotsContext {
        let loader = StorePageContentLoader(client: client)
        let content = try await loader.content(for: app, versionID: nil)
        var context = ScreenshotsContext(content: content)
        await context.readPlatformLocalizations(in: content) { id in try await loader.content(for: app, versionID: id) }
        return context
    }

    func localizations(ofVersion versionID: String) async throws -> [StoreLocale: String] {
        let resources = try await client.appStoreVersionLocalizations(versionID: versionID)
        let localizations = resources.compactMap { resource in
            StoreLocaleCatalog.locale(code: resource.attributes.locale).map { ($0, resource.id) }
        }
        return Dictionary(localizations) { first, _ in first }
    }

    func liveImageData(_ screenshot: LiveScreenshot) async throws -> Data {
        if let missing = screenshot.missingImage { throw missing }
        let width = screenshot.pixelSize?.width ?? ScreenshotDisplayType.iPhone.portraitPixelSize.width
        guard let url = screenshot.imageURL(width: width) else { throw LiveScreenshotImageError.noImage }
        return try await images.data(for: url)
    }
}
