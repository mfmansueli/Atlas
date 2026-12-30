//
//  FakeScreenshotPushServices.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// `ScreenshotPushServices` with a fake App Store Connect, backups and
/// state in memory, and a fixed version context.
@MainActor
final class FakeScreenshotPushServices: ScreenshotPushServices {
    let transport: FakeScreenshotUploadTransport
    let backupStore = InMemoryScreenshotBackupStore()
    let stateStore = InMemoryScreenshotPushStateStore()
    var screenshotsContext: ScreenshotsContext
    /// Where Autopilot's extras go, and Product Page Optimization.
    var extrasLibrary = FakeAssetLibrary()
    var productPageTester = FakeProductPageTesting()
    private(set) var contextCount = 0
    /// The languages of a version a push made, by version ID.
    var madeLocalizations: [String: [StoreLocale: String]] = [:]

    init(transport: FakeScreenshotUploadTransport = FakeScreenshotUploadTransport(), context: ScreenshotsContext) {
        self.transport = transport
        screenshotsContext = context
    }

    var uploads: any ScreenshotUploadTransport { transport }
    var backups: any ScreenshotBackupStore { backupStore }
    var state: any ScreenshotPushStateStore { stateStore }

    func context(for _: StoreApp) async throws -> ScreenshotsContext {
        contextCount += 1
        return screenshotsContext
    }

    func localizations(ofVersion versionID: String) async throws -> [StoreLocale: String] {
        madeLocalizations[versionID] ?? [:]
    }

    func liveImageData(_ screenshot: LiveScreenshot) async throws -> Data {
        Data("file of \(screenshot.id)".utf8)
    }
}
