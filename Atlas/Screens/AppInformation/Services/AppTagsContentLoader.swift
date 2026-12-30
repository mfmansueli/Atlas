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

    /// The two texts the preview needs from `appInfoLocalizations`.
    private struct Texts: Decodable, Sendable {
        var name: String?
        var subtitle: String?
    }

    func content(for app: StoreApp, appInfoID: String?) async throws -> AppTagsContent {
        let tags = try await client.appTags(appID: app.id).map(AppTag.init)
        guard !tags.isEmpty, let appInfoID, !appInfoID.isEmpty else { return AppTagsContent(tags: tags) }
        let texts = try? await texts(appInfoID: appInfoID)
        return AppTagsContent(tags: tags, storeName: texts?.name, subtitle: texts?.subtitle)
    }

    private func texts(appInfoID: String) async throws -> Texts? {
        let resources: [AppStoreConnectResource<Texts>] = try await client.allPages(
            of: "/v1/appInfos/\(appInfoID)/appInfoLocalizations",
            query: [
                URLQueryItem(name: "filter[locale]", value: StoreLocale.englishUS.code),
                URLQueryItem(name: "fields[appInfoLocalizations]", value: "name,subtitle"),
                URLQueryItem(name: "limit", value: "1"),
            ]
        )
        return resources.first?.attributes
    }
}
