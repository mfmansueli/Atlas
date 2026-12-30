//
//  AppTagWrite.swift
//  Atlas
//

import Foundation

/// The write that shows or hides one tag (`PATCH /v1/appTags/{id}`), read
/// back from a change's request, so one put back from Activity is held to
/// the same rules.
struct AppTagWrite: Hashable, Sendable {
    let tagID: String
    let isShown: Bool

    private static let type = "appTags"
    private static let attribute = "visibleInAppStore"

    init(tagID: String, isShown: Bool) {
        self.tagID = tagID
        self.isShown = isShown
    }

    init?(_ request: PushRequest) {
        let prefix = "/v1/\(Self.type)/"
        guard request.method == .patch, request.path.hasPrefix(prefix),
              let isShown = AppInformationWriteDocument.decode(request.body)?.attribute(Self.attribute)?.boolValue else { return nil }
        self.init(tagID: String(request.path.dropFirst(prefix.count)), isShown: isShown)
    }

    init?(_ change: PendingChange) {
        guard let request = change.requests.first, let write = AppTagWrite(request) else { return nil }
        self = write
    }

    var request: PushRequest {
        AppInformationChangeBuilder.patch(Self.type, id: tagID, attributes: [Self.attribute: .bool(isShown)])
    }
}
