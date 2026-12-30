//
//  PushController+AppPreviews.swift
//  Atlas
//

import Foundation

// Files a push uploads, more than one request each: a product page's own
// screenshots or App Previews (`ProductPageScreenshotsPush`), the version's
// App Previews changed by hand in Screenshots (`AppPreviewSetPush`: one
// language's set on one device, uploads before deletes before the order)
// and an event's card or details page (`InAppEventArtworkPush`).
extension PushController {
    /// Sends `request` if it's one of those; false for any other.
    func sendMedia(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        if let screenshots = ProductPageScreenshotsPush(request) {
            try await send(screenshots, at: index, transport: transport)
            return true
        }
        if let previews = AppPreviewSetPush(request) {
            try await send(previews, at: index, transport: transport)
            return true
        }
        guard let artwork = InAppEventArtworkPush(request) else { return false }
        try await send(artwork, at: index, transport: transport)
        return true
    }

    private func send(_ artwork: InAppEventArtworkPush, at index: Int, transport: any PushTransport) async throws {
        defer { update(index) { $0.progressNote = nil } }
        let result = try await artwork.send(
            via: transport, note: { noteRequest($0) },
            progress: { note in update(index) { $0.progressNote = note } },
            processing: { wakeLoop?.yield(.waitingOnApple(index)) },
            pollInterval: { PushSchedule.pollInterval(waitingOnApple: waitingOnApple.count) }
        )
        noteSent(result, isVideo: artwork.isVideo, at: index)
    }

    func noteSent(_ result: MediaPushResult, isVideo: Bool, at index: Int) {
        update(index) { item in
            item.createdID = result.id
            item.doneNote = result.note(isVideo: isVideo)
        }
    }

    func send(_ previews: AppPreviewSetPush, at index: Int, transport: any PushTransport) async throws {
        defer { update(index) { $0.progressNote = nil } }
        let result = try await previews.send(
            via: transport, note: { noteRequest($0) },
            progress: { note in update(index) { $0.progressNote = note } },
            processing: { wakeLoop?.yield(.waitingOnApple(index)) },
            copying: queuedVersions.madeOne ? queuedVersions.pacing : nil,
            pollInterval: { PushSchedule.pollInterval(waitingOnApple: waitingOnApple.count) }
        )
        noteSent(result, isVideo: true, at: index)
    }
}
