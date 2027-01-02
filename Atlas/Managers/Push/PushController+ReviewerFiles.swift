//
//  PushController+ReviewerFiles.swift
//  Atlas
//

import Foundation

/// A file for the reviewer: one queued request the push turns into the
/// upload's requests (`ReviewerFilePush`). Beside it, App Information's
/// other steps that aren't one of Apple's requests as they are: the way
/// back to Apple's license agreement and an encryption declaration's
/// document.
extension PushController {
    /// Sends a purchase's setup step, a file for the reviewer or one of App
    /// Information's steps; false for any other request.
    func sendPurchaseOrReviewerFile(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        if try await sendPurchaseSetupStep(request, at: index, transport: transport) { return true }
        if try await sendReviewerFile(request, at: index, transport: transport) { return true }
        if let removal = LicenseAgreementRemoval(request) {
            try await removal.send(via: transport) { noteRequest($0) }
            return true
        }
        return try await sendEncryptionDocument(request, at: index, transport: transport)
    }

    /// Sends `request` when it uploads a declaration's document; false for
    /// any other.
    private func sendEncryptionDocument(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        guard request.path == EncryptionDocumentPush.collectionPath,
              let document = try EncryptionDocumentPush(request.resolvingCreatedIDs(items[index].createdIDs)) else { return false }
        defer { update(index) { $0.progressNote = nil } }
        try await document.send(
            via: transport,
            note: { noteRequest($0) },
            progress: { note in update(index) { $0.progressNote = note } }
        )
        return true
    }

    /// Sends `request` when it uploads one; false for any other.
    private func sendReviewerFile(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        guard let file = ReviewerFilePush(request) else { return false }
        defer { update(index) { $0.progressNote = nil } }
        try await file.send(
            via: transport,
            note: { noteRequest($0) },
            progress: { note in update(index) { $0.progressNote = note } }
        )
        return true
    }
}
