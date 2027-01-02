//
//  AppTagsContentLoader.swift
//  Atlas
//

import Foundation

/// Reads App Tags from App Store Connect: every tag, then the English
/// (U.S.) name and subtitle the preview draws them under. Without those the
/// tags still show.
struct AppTagsContentLoader: Sendable {
    let client: AppStoreConnectClient

    func content(for app: StoreApp, appInfoID: String?) async throws -> AppTagsContent {
        let tags = try await client.appTags(appID: app.id).map(AppTag.init)
        guard !tags.isEmpty, let appInfoID, !appInfoID.isEmpty else { return AppTagsContent(tags: tags) }
        let texts = try? await texts(appInfoID: appInfoID)
        return AppTagsContent(tags: tags, storeName: texts?.name, subtitle: texts?.subtitle)
    }

    /// From every language's texts, which the Store Page reads too.
    private func texts(appInfoID: String) async throws -> AppInfoLocalizationAttributes? {
        try await client.appInfoLocalizations(appInfoID: appInfoID)
            .first { $0.attributes.locale == StoreLocale.englishUS.code }?.attributes
    }
}
