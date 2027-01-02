//
//  LiveProductPagesServices.swift
//  Atlas
//

import Foundation

/// Reads custom product pages from App Store Connect: the pages and their
/// versions, the languages of the version being edited and of the approved
/// one, and the default page (the version a new page starts from, and the
/// approved version's keywords, the only words a page can choose).
@MainActor
struct LiveProductPagesServices: ProductPagesServices {
    let client: AppStoreConnectClient

    func pages(for app: StoreApp) async throws -> ProductPagesSnapshot {
        async let pagesRead = client.customProductPages(appID: app.id)
        async let defaultRead = defaultPage(for: app)
        var pages = try await pagesRead
        let wanted = pages.flatMap { page in Set([page.editing?.id, page.approved?.id].compactMap(\.self)) }
        let localizations = try await Self.localizations(versionIDs: wanted, client: client)
        for page in pages.indices {
            for version in pages[page].versions.indices {
                pages[page].versions[version].localizations = localizations[pages[page].versions[version].id] ?? []
            }
        }
        return try await ProductPagesSnapshot(pages: pages.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }, defaultPage: defaultRead)
    }

    func pageScreenshots(localizationID: String, locale: String) async throws -> [LiveScreenshotSet] {
        try await client.customProductPageScreenshotSets(localizationID: localizationID, locale: locale)
    }

    func defaultScreenshots(localizationID: String, locale: String) async throws -> [LiveScreenshotSet] {
        try await client.liveScreenshotSets(localizationID: localizationID, locale: locale)
    }

    // MARK: - Reading

    private static func localizations(versionIDs: [String], client: AppStoreConnectClient) async throws -> [String: [ProductPageLocalization]] {
        let read = try await ConcurrentReads.map(versionIDs) { try await client.customProductPageLocalizations(versionID: $0) }
        return Dictionary(zip(versionIDs, read)) { first, _ in first }
    }

    /// The version a new page starts from (App Store Connect's next one,
    /// else the one on the App Store) with its promotional texts, and the
    /// live version's keywords in each language. Which versions those are is
    /// every page's answer (`StorePages.pair`).
    private func defaultPage(for app: StoreApp) async throws -> ProductPageDefault {
        let resources = try await client.appStoreVersions(appID: app.id)
        let versions = StorePageVersion.pickerVersions(from: resources.compactMap { StorePageContentLoader.version($0, isFirstVersion: false) })
        let (live, next) = StorePages.pair(on: StorePageVersion.iOSPlatform, in: versions)
        guard let template = next ?? live else { return ProductPageDefault() }
        let versionIDs = [template.id] + (live.map { $0.id == template.id ? [] : [$0.id] } ?? [])
        let texts = try await ConcurrentReads.map(versionIDs) { [client] in try await client.appStoreVersionLocalizations(versionID: $0) }
        let (templateTexts, liveTexts) = (texts[0], texts[texts.count - 1])
        let keywords = Dictionary(
            liveTexts.map { ($0.attributes.locale, ProductPageChangeBuilder.keywords(in: $0.attributes.keywords ?? "")) }
        ) { first, _ in first }
        let languages = templateTexts.map { localization in
            ProductPageDefaultLanguage(
                id: localization.id, locale: localization.attributes.locale,
                promotionalText: localization.attributes.promotionalText ?? "",
                approvedKeywords: live == nil ? [] : keywords[localization.attributes.locale] ?? []
            )
        }
        return ProductPageDefault(
            versionID: template.id, versionString: template.versionString,
            approvedVersionString: live?.versionString, languages: languages
        )
    }
}
