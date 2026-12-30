//
//  PromotedPicturePush.swift
//  Atlas
//

import Foundation

/// A purchase's picture going up to App Store Connect. Its queued request
/// is the reservation (`POST /v2/subscriptionImages` or
/// `/v2/inAppPurchaseImages`) with the file on this Mac under `atlas` and
/// the version named `{inAppDraft:<owner>}`: the picture goes into the
/// purchase's version that takes edits, the same one its In-App Texts do,
/// found or made while pushing.
///
/// A push only uploads it. Apple looks at it when that version is
/// submitted (`ReviewItemBuilder`).
struct PromotedPicturePush: Hashable, Sendable {
    var owner: PromotedPurchaseOwner
    var fileName: String
    var fileSize: Int
    /// The file in Atlas's own folder.
    var path: String
    /// MD5, lowercase hex.
    var checksum: String

    static let fileKey = "atlas"
    static let pollInterval: Duration = .seconds(2)
    static let timeout: Duration = .seconds(180)

    init(owner: PromotedPurchaseOwner, fileName: String, fileSize: Int, path: String, checksum: String) {
        self.owner = owner
        self.fileName = fileName
        self.fileSize = fileSize
        self.path = path
        self.checksum = checksum
    }

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        guard request.method == .post, PromotedPurchaseKind.allCases.contains(where: { $0.imagesPath == request.path }),
              let body = PromotedRequestBody.object(request),
              let meta = body[Self.fileKey] as? [String: Any], let path = meta["file"] as? String,
              let data = body["data"] as? [String: Any], let version = RetentionJSON.relatedID("version", of: data),
              version.hasPrefix(Self.draftPrefix), version.hasSuffix("}"),
              let owner = PromotedPurchaseOwner(key: String(version.dropFirst(Self.draftPrefix.count).dropLast())),
              let fileName = RetentionJSON.string("fileName", of: data), let fileSize = RetentionJSON.int("fileSize", of: data)
        else { return nil }
        self.init(owner: owner, fileName: fileName, fileSize: fileSize, path: path, checksum: meta["checksum"] as? String ?? "")
    }

    private static let draftPrefix = "{inAppDraft:"

    /// The reservation with the file added, for the queue.
    var request: PushRequest {
        var body = reservationBody(versionID: "\(Self.draftPrefix)\(owner.key)}")
        body[Self.fileKey] = ["file": path, "checksum": checksum]
        return PromotedRequestBody.request(.post, owner.kind.imagesPath, body)
    }

    /// The `POST` Apple gets, into the version found.
    func reservation(versionID: String) -> PushRequest {
        PromotedRequestBody.request(.post, owner.kind.imagesPath, reservationBody(versionID: versionID))
    }

    /// `PATCH …/{id}`: every part is up.
    func commit(id: String) -> PushRequest {
        PromotedRequestBody.request(.patch, "\(owner.kind.imagesPath)/\(id)", [
            "data": ["type": owner.kind.imageType, "id": id, "attributes": ["uploaded": true]],
        ])
    }

    func delete(id: String) -> PushRequest {
        PushRequest(method: .delete, path: "\(owner.kind.imagesPath)/\(id)", body: nil)
    }

    private func reservationBody(versionID: String) -> [String: Any] {
        [
            "data": [
                "type": owner.kind.imageType,
                "attributes": ["fileName": fileName, "fileSize": fileSize],
                "relationships": ["version": PromotedRequestBody.reference(owner.kind.versionType, versionID)],
            ],
        ]
    }
}
