//
//  PrivacyURLsLoader.swift
//  Atlas
//

import Foundation

/// Reads the privacy URLs of every locale from App Store Connect: the app
/// info Store Page edits (the one being prepared, else the live one), and
/// its localizations' `privacyPolicyUrl` and `privacyChoicesUrl`, with
/// `privacyPolicyText` for an app with a tvOS version.
struct PrivacyURLsLoader: Sendable {
    let client: AppStoreConnectClient

    /// The attributes this tab needs from `appInfoLocalizations`.
    private struct Attributes: Decodable, Sendable {
        var locale: String
        var privacyPolicyUrl: String?
        var privacyChoicesUrl: String?
        var privacyPolicyText: String?
    }

    /// Any of a version's: only whether there is one counts.
    private struct VersionAttributes: Decodable, Sendable {
        var platform: String?
    }

    func content(for app: StoreApp) async throws -> PrivacyURLsContent {
        let appInfos = try await client.appInfos(appID: app.id)
        guard let appInfo = StorePageContentLoader.preferredAppInfo(in: appInfos) else {
            throw AppStoreConnectError.notFound(detail: String(localized: "This app has no app information yet."))
        }
        let query = [
            URLQueryItem(name: "fields[appInfoLocalizations]", value: "locale,privacyPolicyUrl,privacyChoicesUrl,privacyPolicyText"),
            URLQueryItem(name: "limit", value: "200"),
        ]
        let resources: [AppStoreConnectResource<Attributes>] = try await client.allPages(
            of: "/v1/appInfos/\(appInfo.id)/appInfoLocalizations",
            query: query
        )
        let locales = resources.compactMap { resource -> PrivacyURLsLocale? in
            guard let locale = StoreLocaleCatalog.locale(code: resource.attributes.locale) else { return nil }
            return PrivacyURLsLocale(
                locale: locale,
                localizationID: resource.id,
                policyURL: resource.attributes.privacyPolicyUrl ?? "",
                choicesURL: resource.attributes.privacyChoicesUrl ?? "",
                tvPolicyText: resource.attributes.privacyPolicyText ?? ""
            )
        }
        let primary = app.primaryLocale.flatMap(StoreLocaleCatalog.resolve)?.locale ?? .englishUS
        return await PrivacyURLsContent(
            appInfoID: appInfo.id, primaryLocale: primary, locales: locales, appInfoState: appInfo.attributes.infoState,
            hasTVOS: hasTVOS(app)
        )
    }

    /// The app has a tvOS version, in any state. One that can't be read
    /// leaves the Apple TV text out rather than failing the URLs.
    private func hasTVOS(_ app: StoreApp) async -> Bool {
        let query = [
            URLQueryItem(name: "filter[platform]", value: Self.tvOS),
            URLQueryItem(name: "fields[appStoreVersions]", value: "platform"),
            URLQueryItem(name: "limit", value: "200"),
        ]
        let versions: [AppStoreConnectResource<VersionAttributes>]? = try? await client.allPages(
            of: "/v1/apps/\(app.id)/appStoreVersions", query: query
        )
        return versions?.contains { $0.attributes.platform == Self.tvOS } ?? false
    }

    private static let tvOS = "TV_OS"
}
