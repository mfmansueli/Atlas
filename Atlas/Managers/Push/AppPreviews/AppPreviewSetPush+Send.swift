//
//  AppPreviewSetPush+Send.swift
//  Atlas
//

import Foundation

extension AppPreviewSetPush {
    /// Uploads the new videos, waits for Apple, deletes the live ones that
    /// go and puts the set in order. A video a push that stopped already
    /// sent isn't sent again. `copying`: the push made the version, and App
    /// Store Connect may still be copying the App Previews of the one before
    /// into it.
    @MainActor
    @discardableResult
    func send(
        via transport: any PushTransport,
        readFile: (String) throws -> Data = { try Data(contentsOf: URL(fileURLWithPath: $0)) },
        sleep: (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
        note: (AppStoreConnectRateLimit?) -> Void = { _ in },
        progress: (String) -> Void = { _ in },
        processing: () -> Void = {},
        copying: QueuedVersionPacing? = nil,
        pollInterval: () -> Duration = { ProductPageScreenshotsPush.pollInterval }
    ) async throws -> MediaPushResult {
        guard let uploads = transport as? any ScreenshotUploadTransport else { throw ProductPageScreenshotsPushError.cannotUpload }
        guard content.slots.count <= Self.media.limit else { throw AppPreviewSetPushError.tooMany(count: content.slots.count) }
        let videos = try videos(readFile: readFile)
        var (setID, target) = try await set(for: videos, via: transport, copying: copying, note: note)
        try await Self.media.delete(target.leftoverIDs, via: transport, note: note)
        let missing = videos.keys.filter { target.sent[$0] == nil }.sorted()
        for (step, index) in missing.enumerated() {
            guard let video = videos[index] else { continue }
            progress(String(localized: "Pushing App Preview \(step + 1) of \(missing.count)", comment: "kind:status"))
            // A set takes 3: a full one gets room for this video only.
            if target.live.count + target.sent.count >= Self.media.limit, let last = target.deletedIDs.popLast() {
                try await Self.media.delete([last], via: transport, note: note)
                target.live.removeAll { $0 == last }
            }
            target.sent[index] = try await Self.media.upload(video, into: setID, via: transport, uploads: uploads, note: note)
        }
        if !target.sent.isEmpty {
            progress(String(localized: "Apple is processing the App Previews", comment: "kind:status"))
            processing()
        }
        let isProcessed = try await waitUntilProcessed(target.sent, via: transport, sleep: sleep, note: note, interval: pollInterval)
        // From the last, as above: a push that stops here is told apart
        // from another set by it (`carried(onto:)`).
        try await Self.media.delete(target.deletedIDs.reversed(), via: transport, note: note)
        target.live.removeAll(where: target.deletedIDs.contains)
        let ids = Self.order(target.content.slots, uploaded: target.sent, live: target.live)
        if !ids.isEmpty {
            try await note(transport.send(Self.media.reorder(setID: setID, ids: ids)).rateLimit)
        }
        return MediaPushResult(id: setID, isProcessing: !isProcessed)
    }

    /// The set's App Previews in the person's order: each place's upload
    /// or its live one, leaving out a live one that's gone.
    static func order(_ slots: [Slot], uploaded: [Int: String], live: [String]) -> [String] {
        slots.enumerated().compactMap { index, slot in
            if slot.file != nil { return uploaded[index] }
            return slot.liveID.flatMap { live.contains($0) ? $0 : nil }
        }
    }

    /// Each new video by place, read before anything is sent.
    private func videos(readFile: (String) throws -> Data) throws -> [Int: MediaSetUpload] {
        var videos: [Int: MediaSetUpload] = [:]
        for (index, slot) in content.slots.enumerated() {
            guard let file = slot.file else { continue }
            do {
                videos[index] = try MediaSetUpload(file: file, data: readFile(file.path))
            } catch {
                throw AppPreviewSetPushError.fileMissing(fileName: file.fileName)
            }
        }
        return videos
    }

    /// The localization's set of the device with the change as it is for it
    /// (`AppPreviewSetTarget`), or a new empty one. Nothing is made when the
    /// set isn't the one the change was made for.
    @MainActor
    private func set(
        for videos: [Int: MediaSetUpload], via transport: any PushTransport, copying: QueuedVersionPacing?,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> (id: String, target: AppPreviewSetTarget) {
        @MainActor
        func read(_: Int) async throws -> (id: String?, target: AppPreviewSetTarget)? {
            let sets = try await transport.fetch(setsPath)
            note(sets.rateLimit)
            let existing = try Self.media.existingSet(in: sets.data, displayType: content.displayType)
            return AppPreviewSetTarget(content, videos: videos, in: existing?.files ?? [], isCopying: copying != nil).map { (existing?.id, $0) }
        }
        let found = if let copying, content.isFromVersionBefore == true { try await copying.first(read) } else { try await read(0) }
        guard let found else { throw copying == nil ? AppPreviewSetPushError.otherAppPreviews : .stillCopying }
        if let id = found.id { return (id, found.target) }
        let created = try await transport.send(createSet)
        note(created.rateLimit)
        return try (ScreenshotUploadRequests.createdID(in: created.data), found.target)
    }

    /// Waits for Apple to process the videos, in order; false when one was
    /// still processing when it stopped looking.
    @MainActor
    private func waitUntilProcessed(
        _ sent: [Int: String], via transport: any PushTransport, sleep: (Duration) async throws -> Void,
        note: (AppStoreConnectRateLimit?) -> Void, interval: () -> Duration
    ) async throws -> Bool {
        guard !sent.isEmpty else { return true }
        let uploads = sent.sorted { $0.key < $1.key }.map { (id: $0.value, fileName: content.slots[$0.key].fileName) }
        return try await Self.media.waitUntilProcessed(uploads, via: transport, sleep: sleep, note: note, interval: interval)
    }
}
