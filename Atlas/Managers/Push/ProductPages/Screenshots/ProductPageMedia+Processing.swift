//
//  ProductPageMedia+Processing.swift
//  Atlas
//

import Foundation

// What a set's push does after the uploads, the same for a product page's
// own screenshots and App Previews (`ProductPageScreenshotsPush`) and the
// version's App Previews by hand (`AppPreviewSetPush`): wait for Apple to
// process each upload, then delete what goes.
@MainActor
extension ProductPageMedia {
    /// Deletes `ids` from their set; one already gone is fine.
    func delete(_ ids: [String], via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws {
        for id in ids {
            do {
                try await note(transport.send(delete(id: id)).rateLimit)
            } catch AppStoreConnectError.notFound {
                // Already gone.
            }
        }
    }

    /// Waits for Apple to process the uploads, by file name. False when one
    /// was still processing after `ProductPageScreenshotsPush.timeout`: Apple
    /// has it and can take up to 24 hours with a video, so the push goes on.
    /// One Apple refuses is deleted, so the set doesn't keep it, and says
    /// why.
    func waitUntilProcessed(
        _ uploads: [(id: String, fileName: String)], via transport: any PushTransport, sleep: (Duration) async throws -> Void,
        note: (AppStoreConnectRateLimit?) -> Void, interval: () -> Duration
    ) async throws -> Bool {
        var waited: Duration = .zero
        for upload in uploads {
            while true {
                let response = try await transport.fetch(statusPath(id: upload.id))
                note(response.rateLimit)
                let state = deliveryState(in: response.data)
                if state?.isComplete == true { break }
                if state?.isFailed == true {
                    try? await delete([upload.id], via: transport, note: note)
                    let details = state?.errors?.compactMap { $0.description ?? $0.code }.joined(separator: " ")
                    throw ProductPageScreenshotsPushError.refused(fileName: upload.fileName, details: details?.isEmpty == false ? details : nil)
                }
                guard waited < ProductPageScreenshotsPush.timeout else { return false }
                let pause = interval()
                try await sleep(pause)
                waited += pause
            }
        }
        return true
    }
}
