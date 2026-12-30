//
//  DebugStorePageServices.swift
//  Atlas
//

#if DEBUG
import Foundation

/// `StorePageServices` for DEBUG scenes: the sample apps' canned data
/// (`DebugStorePageContent`), optionally failing with `error` or slowed by
/// `delay`. Never contacts App Store Connect.
///
/// `opening` puts the section in a scene's state once it has loaded: a
/// view, a locale, an open sheet. It runs once per scene, so navigating
/// away and back behaves normally.
@MainActor
struct DebugStorePageServices: StorePageServices {
    var error: AppStoreConnectError?
    /// How long loading the store page takes.
    var delay: Duration?
    /// How long the In-App Purchase texts take, for the loading scenes.
    var inAppTextsDelay: Duration?
    /// Lumen's subscriptions are in two groups.
    var hasTwoSubscriptionGroups = false
    /// False when only 1.3 is there, on the App Store: the next version
    /// isn't in App Store Connect.
    var hasEditableVersion = true
    /// Where the scene's versions are, shared with its release card and App
    /// Information (`WorkspaceServices.followingOneVersion()`): 1.4 can't
    /// change while Apple has it, and can again once it's taken back.
    var releaseState: DebugReleaseState?
    var translator: any ListingTranslator = DebugListingTranslator()
    var machineTranslations: any MachineTranslationStore = InMemoryMachineTranslationStore(
        storage: DebugStorePageContent.machineTranslationTags
    )
    var opening: Opening?
    /// Lumen's sample screenshots (`ScreenshotsSampleData`).
    var screenshots: any ScreenshotsServices = DebugScreenshotsServices()
    /// What Lumen's project supports; nil hides new languages.
    var appSupport: AppSupportCenter?
    /// The version's build has an Apple Watch app, as App Store Connect
    /// would say once one is attached.
    var buildHasWatchApp = false
    /// What's New texts laid over Lumen's 1.4, by locale: the
    /// release scenes have it written in every language but one.
    var whatsNew: [StoreLocale: String] = [:]
    /// What Apple's public search answers in Check Words; asks nobody.
    var storeSearch = KeywordsDebugData.lookup()
    /// English (U.S.) texts in place of the sample's, as if pushed.
    var englishTexts: [ListingField: String] = [:]
    /// Languages Lumen has no page in, of the sample's.
    var missingLocales: [StoreLocale] = []

    private var phase: DebugReleasePhase {
        releaseState?.phase ?? (hasEditableVersion ? .prepare : .notStarted)
    }

    func hasWatchApp(for _: StoreApp, versionID _: String) async throws -> Bool { buildHasWatchApp }

    func summary(for app: StoreApp) async throws -> StorePageSummary {
        if let error { throw error }
        return DebugSummaries.storePage(for: app.id, phase: phase)
    }

    func content(for app: StoreApp, versionID: String?) async throws -> StorePageContent {
        if let delay { try await Task.sleep(for: delay) }
        if let error { throw error }
        guard app.id == DebugFixtures.AppID.lumen else {
            return DebugStorePageContent.released(appName: app.name, versionString: DebugSummaries.storePage(for: app.id).versionString ?? "1.0")
        }
        var content = DebugStorePageContent.lumen(versionID: versionID, phase: phase)
        if content.version.id == DebugStorePageContent.editableVersionID {
            for (locale, text) in whatsNew {
                content.texts[locale, default: [:]][.whatsNew] = text.isEmpty ? nil : text
            }
            content.texts[.englishUS, default: [:]].merge(englishTexts) { $1 }
        }
        for locale in missingLocales {
            content.locales.removeAll { $0 == locale }
            content.texts[locale] = nil
        }
        return content
    }

    func inAppTexts(for app: StoreApp) async throws -> InAppTextsContent {
        if let inAppTextsDelay { try await Task.sleep(for: inAppTextsDelay) }
        if let error { throw error }
        guard app.id == DebugFixtures.AppID.lumen else { return .empty }
        return hasTwoSubscriptionGroups ? DebugStorePageContent.inAppTextsInTwoGroups : DebugStorePageContent.inAppTexts
    }

    /// Lumen's reviews for Generate Suggestions…: a handful of kinds,
    /// repeated up to `limit`.
    func customerReviews(for app: StoreApp, limit: Int) async throws -> [CustomerReview] {
        if let error { throw error }
        guard app.id == DebugFixtures.AppID.lumen else { return [] }
        let kinds = [
            CustomerReview(rating: 5, title: "Finally private", body: "I write every night and nothing leaves my phone."),
            CustomerReview(rating: 5, title: "Calm", body: "The prompts help on days I don’t know what to write."),
            CustomerReview(rating: 4, title: "Love the mood tags", body: "Search could be faster with years of entries."),
            CustomerReview(rating: 3, title: "Sync", body: "iCloud sync is slow on my old iPad."),
        ]
        return (0..<min(limit, 220)).map { kinds[$0 % kinds.count] }
    }

    /// Runs a scene's setup once, on the first view model that loads.
    @MainActor
    final class Opening {
        private var setUp: (@MainActor (StorePageViewModel) async -> Void)?

        init(_ setUp: @escaping @MainActor (StorePageViewModel) async -> Void) {
            self.setUp = setUp
        }

        func run(on viewModel: StorePageViewModel) async {
            guard let setUp else { return }
            self.setUp = nil
            await setUp(viewModel)
        }
    }
}
#endif
