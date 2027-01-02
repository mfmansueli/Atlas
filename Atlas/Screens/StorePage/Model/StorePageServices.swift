//
//  StorePageServices.swift
//  Atlas
//

import Foundation

/// What the Store Page section needs from outside itself. `LiveStorePageServices`
/// talks to App Store Connect; tests and DEBUG scenes use canned data.
@MainActor
protocol StorePageServices {
    /// The numbers the overview cards and the sidebar show for one app.
    func summary(for app: StoreApp) async throws -> StorePageSummary

    /// The app's versions and one version's texts in every locale: the one
    /// with `versionID`, or the next one (else the live one).
    func content(for app: StoreApp, versionID: String?) async throws -> StorePageContent

    /// The version on the App Store and the next one, each with its texts,
    /// on `platform` (the one `content(for:versionID:)` opens on when nil).
    func pages(for app: StoreApp, platform: String?) async throws -> StorePages

    /// Subscription and in-app purchase names and descriptions.
    func inAppTexts(for app: StoreApp) async throws -> InAppTextsContent

    /// Screenshots: templates, captions, captures and the
    /// live screenshot sets.
    var screenshots: any ScreenshotsServices { get }

    /// Apple Translation, or a stand-in.
    var translator: any ListingTranslator { get }

    /// Where "machine-translated, not reviewed" is kept between launches.
    var machineTranslations: any MachineTranslationStore { get }

    /// The newest App Store reviews, for Generate Suggestions… when the
    /// person allowed them.
    func customerReviews(for app: StoreApp, limit: Int) async throws -> [CustomerReview]

    /// What each app's Xcode project supports (devices and languages), as
    /// its assistant reported it.
    var appSupport: AppSupportCenter? { get }

    /// Apple's public search, for Check Words.
    var storeSearch: StoreSearchLookup { get }

    /// The app's primary category (`AppCategory.id`), for the words people
    /// search most in it. `appInfoID` is the listing's own.
    func primaryCategory(for app: StoreApp, appInfoID: String) async throws -> String?

    /// Whether the build attached to the version has an Apple Watch app, so
    /// App Store Connect wants Apple Watch screenshots.
    func hasWatchApp(for app: StoreApp, versionID: String) async throws -> Bool

    /// Whether that build has nothing but the Apple Watch app.
    func isWatchOnly(for app: StoreApp, versionID: String) async throws -> Bool
}

extension StorePageServices {
    /// One version at a time; `LiveStorePageServices` shares the requests
    /// both need.
    func pages(for app: StoreApp, platform: String?) async throws -> StorePages {
        let opened = try await content(for: app, versionID: nil)
        let platform = platform ?? opened.version.platform ?? StorePageVersion.iOSPlatform
        let pair = StorePages.pair(on: platform, in: opened.versions)
        var pages = StorePages(versions: opened.versions, platform: platform)
        if let live = pair.live {
            pages.live = live.id == opened.version.id ? opened : try await content(for: app, versionID: live.id)
        }
        if let next = pair.next {
            pages.next = next.id == opened.version.id ? opened : try await content(for: app, versionID: next.id)
        }
        return pages
    }

    func customerReviews(for _: StoreApp, limit _: Int) async throws -> [CustomerReview] { [] }

    var appSupport: AppSupportCenter? { nil }

    /// Asks nobody, so a stand-in never reaches Apple by accident.
    var storeSearch: StoreSearchLookup { .none }

    func primaryCategory(for _: StoreApp, appInfoID _: String) async throws -> String? { nil }

    func hasWatchApp(for _: StoreApp, versionID _: String) async throws -> Bool { false }

    func isWatchOnly(for _: StoreApp, versionID _: String) async throws -> Bool { false }
}
