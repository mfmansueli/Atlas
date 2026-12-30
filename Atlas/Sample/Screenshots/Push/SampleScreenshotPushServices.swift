//
//  SampleScreenshotPushServices.swift
//  Atlas
//

import Foundation

/// `ScreenshotPushServices` for the Sample App: uploads go to a made-up App
/// Store Connect kept in the sample's folder, so what's pushed shows as in
/// 1.4 from then on.
@MainActor
final class SampleScreenshotPushServices: ScreenshotPushServices {
    let transport: SampleScreenshotUploadTransport
    let backups: any ScreenshotBackupStore
    let state: any ScreenshotPushStateStore
    private let content: @MainActor (StoreApp) async throws -> ScreenshotsContext

    /// `content` reads Lumen's versions and languages, with what was pushed.
    init(folder: SampleFolder, content: @escaping @MainActor (StoreApp) async throws -> ScreenshotsContext) {
        transport = SampleScreenshotUploadTransport(
            live: ScreenshotsSampleDocuments.live, script: SampleScreenshotUploadScript(delay: .milliseconds(12), usedThisHour: 0),
            folder: folder.url("ScreenshotsLive")
        )
        backups = folder.url("ScreenshotBackups").map(FileScreenshotBackupStore.init(root:)) ?? InMemoryScreenshotBackupStore()
        state = folder.url("ScreenshotPushState").map(FileScreenshotPushStateStore.init(root:)) ?? InMemoryScreenshotPushStateStore()
        self.content = content
    }

    var uploads: any ScreenshotUploadTransport { transport }

    /// Lumen's version, with a localization for every language of the set.
    func context(for app: StoreApp) async throws -> ScreenshotsContext {
        var context = try await content(app)
        for (locale, id) in Self.localizations where context.localizations[locale] == nil { context.localizations[locale] = id }
        transport.register(localizations: context.localizations)
        return context
    }

    func localizations(ofVersion _: String) async throws -> [StoreLocale: String] {
        transport.register(localizations: Self.localizations)
        return Self.localizations
    }

    private static var localizations: [StoreLocale: String] {
        ScreenshotsSampleData.scope.reduce(into: [:]) { all, code in
            if let locale = StoreLocaleCatalog.locale(code: code) { all[locale] = "sample-loc-\(code)" }
        }
    }

    /// The pushed file, or a made-up screenshot drawn small.
    func liveImageData(_ screenshot: LiveScreenshot) async throws -> Data {
        if let data = transport.data(forScreenshot: screenshot.id) { return data }
        let services = SampleScreenshotsServices()
        services.drawsPushedLiveSets = true
        guard let image = await services.liveImage(screenshot, pixelWidth: 480), let data = ScreenshotPNG.data(image) else {
            throw ScreenshotPushFailure.image
        }
        return data
    }
}
