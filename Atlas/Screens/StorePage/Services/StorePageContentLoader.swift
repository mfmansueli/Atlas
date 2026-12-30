//
//  StorePageContentLoader.swift
//  Atlas
//

import Foundation

/// Reads one app's store page from App Store Connect: its versions, the
/// app info that goes with the chosen one (being prepared, or the App
/// Store's) with its state, and both kinds of localization.
struct StorePageContentLoader: Sendable {
    let client: AppStoreConnectClient

    func content(for app: StoreApp, versionID: String?) async throws -> StorePageContent {
        let versions = try await versions(of: app)
        guard let version = versions.first(where: { $0.id == versionID }) ?? StorePageVersion.preferred(in: versions) else {
            throw AppStoreConnectError.notFound(detail: nil)
        }
        return try await content(for: app, version: version, versions: versions, appInfos: client.appInfos(appID: app.id))
    }

    /// The live version and the next one on `platform`, reading the lists
    /// they share once.
    func pages(for app: StoreApp, platform: String?) async throws -> StorePages {
        let versions = try await versions(of: app)
        let platform = platform ?? StorePageVersion.preferred(in: versions)?.platform ?? StorePageVersion.iOSPlatform
        let pair = StorePages.pair(on: platform, in: versions)
        let appInfos = try await client.appInfos(appID: app.id)
        var pages = StorePages(versions: versions, platform: platform)
        if let live = pair.live { pages.live = try await content(for: app, version: live, versions: versions, appInfos: appInfos) }
        if let next = pair.next { pages.next = try await content(for: app, version: next, versions: versions, appInfos: appInfos) }
        return pages
    }

    /// The versions Atlas shows; throws why when there's none.
    private func versions(of app: StoreApp) async throws -> [StorePageVersion] {
        let resources = try await client.appStoreVersions(appID: app.id)
        let platforms = resources.map(\.attributes.platform)
        let versions = StorePageVersion.pickerVersions(from: resources.compactMap {
            Self.version($0, isFirstVersion: StorePageVersion.isOnlyVersion(of: $0.attributes.platform, among: platforms))
        })
        guard !versions.isEmpty else { throw AppStoreConnectError.notFound(detail: Self.noVersionDetail(resources)) }
        return versions
    }

    private func content(
        for app: StoreApp, version: StorePageVersion, versions: [StorePageVersion], appInfos: [AppStoreConnectResource<AppInfoAttributes>]
    ) async throws -> StorePageContent {
        guard let appInfo = Self.appInfo(for: version, in: appInfos) else {
            throw AppStoreConnectError.notFound(detail: String(localized: "This app has no app information yet."))
        }
        let infoLocalizations = try await client.appInfoLocalizations(appInfoID: appInfo.id)
        let versionLocalizations = try await client.appStoreVersionLocalizations(versionID: version.id)

        let primary = app.primaryLocale.flatMap(StoreLocaleCatalog.resolve)?.locale ?? .englishUS
        var ids = ListingResourceIDs(versionID: version.id, appInfoID: appInfo.id)
        var locales: [StoreLocale] = []
        var texts: [StoreLocale: [ListingField: String]] = [:]
        for resource in infoLocalizations {
            guard let locale = StoreLocaleCatalog.locale(code: resource.attributes.locale) else { continue }
            ids.appInfoLocalizations[locale] = resource.id
            if !locales.contains(locale) { locales.append(locale) }
            texts[locale, default: [:]].merge(resource.attributes.texts) { _, new in new }
        }
        for resource in versionLocalizations {
            guard let locale = StoreLocaleCatalog.locale(code: resource.attributes.locale) else { continue }
            ids.versionLocalizations[locale] = resource.id
            if !locales.contains(locale) { locales.append(locale) }
            texts[locale, default: [:]].merge(resource.attributes.texts) { _, new in new }
        }
        return StorePageContent(
            appName: app.name,
            primaryLocale: primary,
            versions: versions,
            version: version,
            locales: locales,
            texts: texts,
            ids: ids,
            appInfoState: appInfo.attributes.infoState
        )
    }

    /// Replaced or removed versions aren't shown; one in a state Atlas
    /// doesn't know is, to read.
    static func version(_ resource: AppStoreConnectResource<AppStoreVersionAttributes>, isFirstVersion: Bool) -> StorePageVersion? {
        guard let state = ListingVersionState(listed: resource.attributes.state) else { return nil }
        return StorePageVersion(
            id: resource.id,
            listingVersion: ListingVersion(resource.attributes.versionString, state: state, isFirstVersion: isFirstVersion),
            platform: resource.attributes.platform,
            createdDate: resource.attributes.createdDate.flatMap { try? Date($0, strategy: .iso8601) }
        )
    }

    /// Why there's no version to open: none at all, or only ones in states
    /// this page doesn't show, named so the cause is visible ("1.0
    /// (REPLACED_WITH_NEW_VERSION)") instead of "no version yet".
    static func noVersionDetail(_ resources: [AppStoreConnectResource<AppStoreVersionAttributes>]) -> String {
        guard !resources.isEmpty else { return String(localized: "This app has no App Store version yet.") }
        let listed = resources.map {
            "\($0.attributes.versionString) (\($0.attributes.state ?? String(localized: "no state", comment: "kind:other")))"
        }.joined(separator: ", ")
        return String(localized: "None of its App Store versions is in a state Atlas reads: \(listed).")
    }

    /// The app info whose name and subtitle go with `version`: the App
    /// Store's for the live one, the one being prepared for the next.
    static func appInfo(
        for version: StorePageVersion, in appInfos: [AppStoreConnectResource<AppInfoAttributes>]
    ) -> AppStoreConnectResource<AppInfoAttributes>? {
        guard version.state.isLive else { return preferredAppInfo(in: appInfos) }
        return appInfos.first { $0.attributes.infoState == .readyForDistribution } ?? preferredAppInfo(in: appInfos)
    }

    /// The app info being prepared with the next version, else the live one.
    static func preferredAppInfo(in appInfos: [AppStoreConnectResource<AppInfoAttributes>]) -> AppStoreConnectResource<AppInfoAttributes>? {
        appInfos.first { !$0.attributes.infoState.isFinished }
            ?? appInfos.first { $0.attributes.infoState == .readyForDistribution }
            ?? appInfos.first
    }
}
