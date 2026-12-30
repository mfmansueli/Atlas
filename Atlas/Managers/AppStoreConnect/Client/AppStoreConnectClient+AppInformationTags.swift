//
//  AppStoreConnectClient+AppInformationTags.swift
//  Atlas
//

import Foundation

// App Tags. Showing or hiding one is a `PushRequest`: `PATCH
// /v1/appTags/{id}` with `visibleInAppStore` (`AppTagWrite`).
extension AppStoreConnectClient {
    /// Every tag Apple gave the app, shown or hidden
    /// (`GET /v1/apps/{id}/appTags`).
    func appTags(appID: String) async throws -> [AppStoreConnectResource<AppTagAttributes>] {
        try await allPages(of: AppTagListRequest.path(appID: appID), query: AppTagListRequest.query)
    }
}
