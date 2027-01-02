//
//  FamilyTestFixtures.swift
//  AtlasTests
//

#if DEBUG
import Foundation
@testable import Atlas

/// An app made only for one platform: its context, and a loaded Screenshots
/// view model on it.
@MainActor
enum FamilyTestFixtures {
    /// Version 1.4 with English (U.S.) and German pages, on the platform (or
    /// with the build) that says `family`.
    static func context(_ family: AppScreenshotFamily) -> ScreenshotsContext {
        var content = SampleStorePageContent.lumen(versionID: nil)
        content.version.platform = switch family {
        case .mac: ScreenshotsContext.macPlatform
        case .vision: ScreenshotsContext.visionPlatform
        case .iOS, .watch: StorePageVersion.iOSPlatform
        }
        content.versions = [content.version]
        var context = ScreenshotsContext(content: content)
        context.hasWatchApp = family == .watch
        context.isWatchOnly = family == .watch
        return context
    }

    static func viewModel(
        _ family: AppScreenshotFamily,
        document: ScreenshotsDocument? = nil,
        live: LiveScreenshots = LiveScreenshots()
    ) async -> ScreenshotsViewModel {
        let services = FakeScreenshotsServices(document: document, live: live)
        let model = ScreenshotsViewModel(app: ScreenshotsTestFixtures.app, services: services, context: context(family))
        await model.load()
        model.renderQueue.cancel()
        return model
    }

    static func live(_ display: ScreenshotDisplayType, locale: StoreLocale = .englishUS) -> LiveScreenshots {
        LiveScreenshots(screenshotSets: [ScreenshotPushTestFixtures.liveSet(locale, display: display, count: 2)])
    }
}
#endif
