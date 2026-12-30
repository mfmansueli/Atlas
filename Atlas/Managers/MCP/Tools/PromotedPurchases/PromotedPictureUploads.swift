//
//  PromotedPictureUploads.swift
//  Atlas
//

import Foundation

/// Pictures an assistant sent or rendered for promoted purchases this
/// launch, waiting to be named by `fileId`. The upload link's secret is this
/// launch's token, which only `get_promoted_purchases` hands out.
@MainActor
final class PromotedPictureUploads {
    static let shared = PromotedPictureUploads()

    let token: String
    private var uploads: [String: (appID: StoreApp.ID, file: PromotedPictureFile)] = [:]

    init(token: String = UUID().uuidString.lowercased()) {
        self.token = token
    }

    func add(_ file: PromotedPictureFile, appID: StoreApp.ID) {
        uploads[file.id] = (appID, file)
    }

    /// The file sent for `appID` with this id; nil for another app's.
    func file(id: String, appID: StoreApp.ID) -> PromotedPictureFile? {
        guard let upload = uploads[id], upload.appID == appID else { return nil }
        return upload.file
    }
}
