//
//  LiveStorePageServices.swift
//  Atlas
//

import Foundation

/// The real `StorePageServices`, backed by App Store Connect. Requests go
/// one at a time, which keeps the hourly quota for the person's own work and
/// the order predictable.
@MainActor
struct LiveStorePageServices: StorePageServices {
    let client: AppStoreConnectClient
    var machineTranslations: any MachineTranslationStore = FileMachineTranslationStore.shared
    var translator: any ListingTranslator = AppleListingTranslator()

    func summary(for app: StoreApp) async throws -> StorePageSummary {
        let content = try await content(for: app, versionID: nil)
        let tags = MachineTranslationScope.tags(in: machineTranslations, appID: app.id, ids: content.ids)
        return content.summary(machineTranslated: tags)
    }

    func content(for app: StoreApp, versionID: String?) async throws -> StorePageContent {
        try await StorePageContentLoader(client: client).content(for: app, versionID: versionID)
    }

    func pages(for app: StoreApp, platform: String?) async throws -> StorePages {
        try await StorePageContentLoader(client: client).pages(for: app, platform: platform)
    }

    func inAppTexts(for app: StoreApp) async throws -> InAppTextsContent {
        try await InAppTextsLoader(client: client).content(for: app)
    }

    var screenshots: any ScreenshotsServices {
        LiveScreenshotsServices(client: client)
    }

    var appSupport: AppSupportCenter? { .shared }

    var storeSearch: StoreSearchLookup { .live }

    func primaryCategory(for _: StoreApp, appInfoID: String) async throws -> String? {
        try await client.appInfoDetail(appInfoID: appInfoID)?.relationshipID("primaryCategory")
    }

    func hasWatchApp(for _: StoreApp, versionID: String) async throws -> Bool {
        try await client.versionHasWatchApp(versionID: versionID)
    }

    func isWatchOnly(for _: StoreApp, versionID: String) async throws -> Bool {
        try await client.versionIsWatchOnly(versionID: versionID)
    }
}
