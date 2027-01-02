//
//  PrivacyURLsLoader.swift
//  Atlas
//

import Foundation

/// Reads the privacy URLs of every locale from App Store Connect: the app
/// info Store Page edits (the one being prepared, else the live one), and
/// its localizations' `privacyPolicyUrl` and `privacyChoicesUrl`, with
/// `privacyPolicyText` for an app with a tvOS version. All three come from
/// what Store Page and the rest of App Information read too, so a visit
/// after theirs asks Apple nothing.
struct PrivacyURLsLoader: Sendable {
    let client: AppStoreConnectClient

    func content(for app: StoreApp) async throws -> PrivacyURLsContent {
        async let hasTVOS = hasTVOS(app)
        let appInfos = try await client.appInfos(appID: app.id)
        guard let appInfo = StorePageContentLoader.preferredAppInfo(in: appInfos) else {
            throw AppStoreConnectError.notFound(detail: String(localized: "This app has no app information yet."))
        }
        let resources = try await client.appInfoLocalizations(appInfoID: appInfo.id)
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
            hasTVOS: hasTVOS
        )
    }

    /// The app has a tvOS version, in any state. One that can't be read
    /// leaves the Apple TV text out rather than failing the URLs.
    private func hasTVOS(_ app: StoreApp) async -> Bool {
        let versions = try? await client.appStoreVersions(appID: app.id)
        return versions?.contains { $0.attributes.platform == "TV_OS" } ?? false
    }
}
