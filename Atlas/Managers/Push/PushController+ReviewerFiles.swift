//
//  PushController+ReviewerFiles.swift
//  Atlas
//

import Foundation

/// A file for the reviewer: one queued request the push turns into the
/// upload's requests (`ReviewerFilePush`).
extension PushController {
    /// Sends a purchase's setup step, or a file for the reviewer; false
    /// for any other request.
    func sendPurchaseOrReviewerFile(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        if try await sendPurchaseSetupStep(request, at: index, transport: transport) { return true }
        return try await sendReviewerFile(request, at: index, transport: transport)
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
