//
//  FamilyDebugStorePageServices.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Lumen Journal as an app for one platform: the sample's store page, with
/// every version on that platform, or on iOS with a build that has nothing
/// but the Apple Watch app.
struct FamilyDebugStorePageServices: StorePageServices {
    let family: AppScreenshotFamily
    var base: SampleStorePageServices
    /// The version's languages, by App Store Connect code; nil for all of
    /// the sample's.
    var languages: [String]?

    /// App Store Connect's platform: a watch app's versions are iOS ones.
    private var platform: String {
        switch family {
        case .mac: ScreenshotsContext.macPlatform
        case .vision: ScreenshotsContext.visionPlatform
        case .iOS, .watch: StorePageVersion.iOSPlatform
        }
    }

    func summary(for app: StoreApp) async throws -> StorePageSummary { try await base.summary(for: app) }

    func content(for app: StoreApp, versionID: String?) async throws -> StorePageContent {
        var content = try await base.content(for: app, versionID: versionID)
        content.version.platform = platform
        for index in content.versions.indices { content.versions[index].platform = platform }
        if let languages {
            content.locales.removeAll { !languages.contains($0.code) }
            content.texts = content.texts.filter { languages.contains($0.key.code) }
            content.ids.versionLocalizations = content.ids.versionLocalizations.filter { languages.contains($0.key.code) }
        }
        return content
    }

    func inAppTexts(for app: StoreApp) async throws -> InAppTextsContent { try await base.inAppTexts(for: app) }

    var screenshots: any ScreenshotsServices { base.screenshots }

    var translator: any ListingTranslator { base.translator }

    var machineTranslations: any MachineTranslationStore { base.machineTranslations }

    var storeSearch: StoreSearchLookup { base.storeSearch }

    func hasWatchApp(for _: StoreApp, versionID _: String) async throws -> Bool { family == .watch }

    func isWatchOnly(for _: StoreApp, versionID _: String) async throws -> Bool { family == .watch }
}
#endif
