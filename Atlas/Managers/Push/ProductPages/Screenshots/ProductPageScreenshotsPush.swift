//
//  ProductPageScreenshotsPush.swift
//  Atlas
//

import Foundation

/// One language's screenshots (or App Previews) on one device for a custom
/// product page (board 52), made by Make Screenshots for This Page or
/// chosen with Choose Files…. The push finds the
/// page's version that takes edits (or makes one, once per page in a
/// push), the language (made when the version hasn't it) and its set of
/// that device (made when it has none), uploads each screenshot, waits for
/// Apple to process them, deletes the ones the set had and puts the new
/// ones in order. The default page's screenshots don't change.
///
/// It travels in Review & Push as a `POST /v1/appScreenshotSets` whose body
/// is this push (`ProductPageScreenshotsPush.Body`), never sent as is.
struct ProductPageScreenshotsPush: Hashable, Sendable {
    struct Body: Codable, Hashable, Sendable {
        var productPageScreenshots: Content
    }

    struct File: Codable, Hashable, Sendable {
        /// On this Mac, in `PageShotsStudio`'s folder.
        var path: String
        var fileName: String
        var fileSize: Int
        /// MD5.
        var checksum: String
        /// An App Preview's type, e.g. "video/quicktime"; nil for a
        /// screenshot.
        var mimeType: String?
    }

    struct Content: Codable, Hashable, Sendable {
        var appID: String
        /// A draft's ID until it's pushed: the push finds the page by name.
        var pageID: String
        var pageName: String
        /// The deep link a version this push makes keeps.
        var currentDeepLink: String?
        var locale: String
        var displayType: ScreenshotDisplayType
        var files: [File]
        /// Nil (from before App Previews) is screenshots.
        var media: ProductPageMedia?
        /// Nil is a custom product page; a page test sends its versions'
        /// sets the same way.
        var owner: MediaSetOwner?
    }

    static let path = "/v1/appScreenshotSets"
    static let maxScreenshots = 10
    static let pollInterval: Duration = .seconds(2)
    static let timeout: Duration = .seconds(180)

    var content: Content

    var media: ProductPageMedia { content.media ?? .screenshots }
    var owner: MediaSetOwner { content.owner ?? .customProductPage }

    init(_ content: Content) {
        self.content = content
    }

    init?(_ request: PushRequest) {
        guard request.method == .post, request.path == Self.path, let body = request.body,
              let decoded = try? JSONDecoder().decode(Body.self, from: body)
        else { return nil }
        content = decoded.productPageScreenshots
    }

    var request: PushRequest {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let body = (try? encoder.encode(Body(productPageScreenshots: content))) ?? Data()
        return PushRequest(method: .post, path: Self.path, body: body)
    }

    /// The page is a draft made in Atlas: its ID is found by name.
    var needsPageID: Bool { ProductPageDraft.isDraftID(content.pageID) }

    /// Changes of one page's language wait for each other: they share its
    /// localization.
    var resourceKey: String { "pageScreenshots:\(content.appID):\(ProductPageBrief.key(content.pageName)):\(content.locale)" }

    // MARK: - Requests

    static func pagesPath(appID: String) -> String {
        "/v1/apps/\(appID)/appCustomProductPages?fields%5BappCustomProductPages%5D=name&limit=200"
    }

    /// The page named `name` in a pages response, case and spaces at the
    /// ends ignored.
    static func pageID(named name: String, in data: Data) -> String? {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        let pages = object?["data"] as? [[String: Any]] ?? []
        return pages.first { page in
            let attributes = page["attributes"] as? [String: Any]
            return (attributes?["name"] as? String).map(ProductPageBrief.key) == ProductPageBrief.key(name)
        }?["id"] as? String
    }

    func setsPath(localizationID: String) -> String {
        media.setsPath(localizationID: localizationID, displayType: content.displayType, owner: owner)
    }

    func createSet(localizationID: String) -> PushRequest {
        media.createSet(localizationID: localizationID, displayType: content.displayType, owner: owner)
    }

    /// The set of this device in a sets response, and what it holds.
    func existingSet(in data: Data) throws -> (id: String, files: [MediaSetFile])? {
        try media.existingSet(in: data, displayType: content.displayType)
    }

    // MARK: - Sending

    /// Uploads the screenshots into `localizationID` and replaces what its
    /// set of this device had. What a push that stopped already sent isn't
    /// sent again.
    @MainActor
    @discardableResult
    func send(
        into localizationID: String,
        via transport: any PushTransport,
        readFile: (String) throws -> Data = { try Data(contentsOf: URL(fileURLWithPath: $0)) },
        sleep: (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
        note: (AppStoreConnectRateLimit?) -> Void = { _ in },
        progress: (String) -> Void = { _ in },
        processing: () -> Void = {},
        pollInterval: () -> Duration = { Self.pollInterval }
    ) async throws -> MediaPushResult {
        guard let uploads = transport as? any ScreenshotUploadTransport else { throw ProductPageScreenshotsPushError.cannotUpload }
        let files = try content.files.map { file in
            do {
                return try MediaSetUpload(file: file, data: readFile(file.path))
            } catch {
                throw ProductPageScreenshotsPushError.fileMissing(fileName: file.fileName)
            }
        }
        var (setID, old) = try await set(in: localizationID, via: transport, note: note)
        var sent = ProductPageMedia.takeSent(Dictionary(uniqueKeysWithValues: files.map(\.checksum).enumerated().map { ($0, $1) }), from: &old)
        let missing = files.indices.filter { sent[$0] == nil }
        try await media.deleteLeftovers(of: missing.map { files[$0] }, in: &old, via: transport, note: note)
        for (step, index) in missing.enumerated() {
            progress(media == .appPreviews
                ? String(localized: "Pushing App Preview \(step + 1) of \(missing.count)")
                : String(localized: "Pushing screenshot \(step + 1) of \(missing.count)"))
            // A full set takes a new one only once one of the old ones is
            // gone: the last, so the first people see stay the longest.
            if old.count + sent.count >= media.limit, let last = old.popLast() {
                try await media.delete([last.id], via: transport, note: note)
            }
            sent[index] = try await media.upload(files[index], into: setID, via: transport, uploads: uploads, note: note)
        }
        progress(media == .appPreviews
            ? String(localized: "Apple is processing the App Previews") : String(localized: "Apple is processing the screenshots"))
        processing()
        let ids = files.indices.compactMap { sent[$0] }
        let isProcessed = try await media.waitUntilProcessed(
            zip(ids, files).map { ($0, $1.file.fileName) }, via: transport, sleep: sleep, note: note, interval: pollInterval
        )
        try await media.delete(old.map(\.id), via: transport, note: note)
        try await note(transport.send(media.reorder(setID: setID, ids: ids)).rateLimit)
        return MediaPushResult(id: setID, isProcessing: !isProcessed)
    }

    /// The language's set of this device and what it holds, or a new empty
    /// one.
    @MainActor
    private func set(
        in localizationID: String, via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> (id: String, files: [MediaSetFile]) {
        let sets = try await transport.fetch(setsPath(localizationID: localizationID))
        note(sets.rateLimit)
        if let existing = try existingSet(in: sets.data) { return existing }
        let created = try await transport.send(createSet(localizationID: localizationID))
        note(created.rateLimit)
        return try (ScreenshotUploadRequests.createdID(in: created.data), [])
    }
}
