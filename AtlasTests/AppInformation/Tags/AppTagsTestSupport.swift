//
//  AppTagsTestSupport.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Lumen's tags for the App Tags tests, and Apple's answers with them.
enum AppTagsTestSupport {
    static let appID = AppInformationTestSupport.appID
    static let builder = AppInformationTestSupport.builder
    static let listPath = AppTagListRequest.pathWithQuery(appID: appID)

    static func tag(_ id: String, _ name: String, shown: Bool = true) -> AppTag { AppTag(id: id, name: name, isShown: shown) }

    static let meditation = tag("t1", "Meditation")
    static let journaling = tag("t2", "Journaling")
    static let mood = tag("t3", "Mood Tracking")

    static func table(_ tags: [AppTag], changes: [PendingChange] = []) -> AppTagsTable {
        AppTagsTable(builder: builder, tags: tags, changes: changes)
    }

    /// The change that shows or hides `tag`, made while Apple had `tags`.
    static func change(_ tag: AppTag, toShown isShown: Bool, among tags: [AppTag], at seconds: TimeInterval = 0) -> PendingChange {
        let shown = tags.filter(\.isShown).map(\.id)
        guard var change = builder.appTagChange(tag, toShown: isShown, shownAtApple: shown, source: .you) else {
            preconditionFailure("\(tag.name) is already that way")
        }
        change.createdAt = Date(timeIntervalSince1970: seconds)
        return change
    }

    /// `GET /v1/apps/{id}/appTags`, with the next page's address if any.
    static func page(_ tags: [AppTag], next: String? = nil) -> String {
        let data = tags.map { #"{"type":"appTags","id":"\#($0.id)","attributes":{"name":"\#($0.name)","visibleInAppStore":\#($0.isShown)}}"# }
        let links = next.map { #","links":{"next":"\#($0)"}"# } ?? ""
        return #"{"data":[\#(data.joined(separator: ","))]\#(links)}"#
    }
}
