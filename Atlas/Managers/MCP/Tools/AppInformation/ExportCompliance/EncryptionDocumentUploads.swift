//
//  EncryptionDocumentUploads.swift
//  Atlas
//

import Foundation

/// Encryption documents an assistant sent to this launch's upload link,
/// waiting to be named by `fileId` in `propose_export_compliance`. Atlas is
/// sandboxed, so it can't read the assistant's files by path; the link's
/// secret is this launch's token, which only `get_export_compliance` hands
/// out.
@MainActor
final class EncryptionDocumentUploads {
    static let shared = EncryptionDocumentUploads()

    let token: String
    private var uploads: [String: (appID: StoreApp.ID, file: ChosenReviewerFile)] = [:]

    init(token: String = UUID().uuidString.lowercased()) {
        self.token = token
    }

    func add(_ file: ChosenReviewerFile, appID: StoreApp.ID) {
        uploads[file.id] = (appID, file)
    }

    /// The file sent for `appID` with this id; nil for another app's.
    func file(id: String, appID: StoreApp.ID) -> ChosenReviewerFile? {
        guard let upload = uploads[id], upload.appID == appID else { return nil }
        return upload.file
    }
}
