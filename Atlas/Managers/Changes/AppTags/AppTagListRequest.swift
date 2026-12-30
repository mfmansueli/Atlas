//
//  AppTagListRequest.swift
//  Atlas
//

import Foundation

/// The read of an app's tags (`GET /v1/apps/{id}/appTags`), for the page and
/// for the check before a push. `territories` isn't asked for: Apple
/// deprecates it and says requests that use it will fail once it's gone.
enum AppTagListRequest {
    static func path(appID: StoreApp.ID) -> String { "/v1/apps/\(appID)/appTags" }

    static let query = [
        URLQueryItem(name: "fields[appTags]", value: "name,visibleInAppStore"),
        URLQueryItem(name: "limit", value: "200"),
    ]

    /// With the query, for a push's `GET`.
    static func pathWithQuery(appID: StoreApp.ID) -> String {
        path(appID: appID) + "?fields%5BappTags%5D=name,visibleInAppStore&limit=200"
    }

    /// The read a push makes before it shows or hides a tag. Nothing is
    /// compared at a place in the list: the push looks for the tag.
    static func check(appID: StoreApp.ID) -> ConflictCheck {
        ConflictCheck(path: pathWithQuery(appID: appID), keyPath: [], expected: nil)
    }
}
