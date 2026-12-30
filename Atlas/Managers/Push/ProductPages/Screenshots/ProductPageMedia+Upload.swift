//
//  ProductPageMedia+Upload.swift
//  Atlas
//

import Foundation

// Sending one file into a set, the same for a product page's own
// screenshots and App Previews (`ProductPageScreenshotsPush`) and the
// version's App Previews by hand (`AppPreviewSetPush`): what a push that
// stopped already sent is found again, and what fails leaves nothing behind.
@MainActor
extension ProductPageMedia {
    /// The files of `checksums` (by place) the set already has, taken out of
    /// `files`: a push that stopped halfway sent them. `except` are the
    /// ones the change already knows, which it keeps or deletes itself.
    nonisolated static func takeSent(_ checksums: [Int: String], from files: inout [MediaSetFile], except known: Set<String> = []) -> [Int: String] {
        var sent: [Int: String] = [:]
        for place in checksums.keys.sorted() {
            guard let checksum = checksums[place],
                  let index = files.firstIndex(where: { !known.contains($0.id) && $0.holds(checksum: checksum) })
            else { continue }
            sent[place] = files.remove(at: index).id
        }
        return sent
    }

    /// Deletes what `uploads` reserved in an earlier push and never
    /// finished, and takes it out of `files`.
    func deleteLeftovers(
        of uploads: [MediaSetUpload], in files: inout [MediaSetFile], via transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws {
        let leftovers = Set(files.filter { file in uploads.contains(where: file.isLeftover) }.map(\.id))
        files.removeAll { leftovers.contains($0.id) }
        try await delete(leftovers.sorted(), via: transport, note: note)
    }

    /// Reserves the file in the set, sends its parts and commits it.
    /// Returns its ID. When something fails, its reservation is deleted, so
    /// the set keeps no empty file.
    func upload(
        _ upload: MediaSetUpload, into setID: String, via transport: any PushTransport, uploads: any ScreenshotUploadTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> String {
        let reserved = try await transport.send(reserve(upload.file, fileSize: upload.data.count, setID: setID))
        note(reserved.rateLimit)
        let reservation = try ScreenshotUploadRequests.reservation(in: reserved.data)
        do {
            for operation in reservation.operations {
                try await uploads.upload(operation, data: upload.data) { _ in }
            }
            try await commit(reservation.id, checksum: upload.checksum, via: transport, note: note)
        } catch {
            await takeBack(reservation.id, via: transport)
            throw error
        }
        return reservation.id
    }

    /// Says every part is up. Without an answer Apple may have taken it all
    /// the same: its state says so.
    private func commit(
        _ id: String, checksum: String, via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void
    ) async throws {
        do {
            try await note(transport.send(commit(id: id, checksum: checksum)).rateLimit)
        } catch where PushController.mayHaveGoneThrough(error) {
            guard let status = try? await transport.fetch(statusPath(id: id)), let state = deliveryState(in: status.data),
                  state.state != "AWAITING_UPLOAD"
            else { throw error }
        }
    }

    /// Deletes a reservation that won't be committed, also when the push
    /// itself was cancelled. Offline it stays: the next push takes it back
    /// (`MediaSetFile.isLeftover`).
    private func takeBack(_ id: String, via transport: any PushTransport) async {
        let request = delete(id: id)
        await Task { _ = try? await transport.send(request) }.value
    }
}
