//
//  MCPServerController+PromotedPictures.swift
//  Atlas
//

import Foundation

/// The promoted picture upload link: an assistant sends a purchase's 1024 ×
/// 1024 JPG or PNG with `curl --data-binary`, then names the returned
/// `fileId` in `propose_promoted_purchase` or `propose_promoted_picture`.
/// A file Apple would refuse is refused here, with what to fix.
extension MCPServerController {
    func receivePromotedPictureUpload(
        _ request: HTTPRequest,
        uploads: PromotedPictureUploads = .shared,
        folder: PromotedPictureFolder = .shared
    ) async -> HTTPResponse {
        guard Self.isLocal(origin: request.header("origin")), Self.isLocal(host: request.header("host")) else {
            return .text(403, "Only clients on this Mac may connect.")
        }
        guard request.method == "POST" || request.method == "PUT" else { return .text(405, headers: ["Allow": "POST, PUT"]) }
        let parts = request.path.dropFirst(MCPEndpoint.promotedPicturePath.count).split(separator: "/", omittingEmptySubsequences: true)
        guard parts.count == 2, String(parts[0]) == uploads.token else {
            return .json(["error": "Unknown upload link; call get_promoted_purchases for this launch's promotedPictureUploadURL."] as JSONValue, status: 404)
        }
        guard !request.body.isEmpty else {
            return .json(["error": "The body is empty: send the file's bytes with curl --data-binary @picture.png."] as JSONValue, status: 400)
        }
        guard let workspace else { return .json(["error": "Atlas isn't ready yet; try again."] as JSONValue, status: 503) }
        do {
            let app = try await workspace.app(matching: String(parts[1]).removingPercentEncoding ?? String(parts[1]))
            let name = Self.queryValue("name", in: request.target) ?? "picture.png"
            let file = try folder.save(request.body, fileName: name, appID: app.id)
            uploads.add(file, appID: app.id)
            let result: JSONValue = [
                "fileId": .string(file.id),
                "fileName": .string(file.fileName),
                "then": "render_promoted_picture with this fileId to look at it and check it, then propose_promoted_purchase or propose_promoted_picture",
            ]
            return .json(result)
        } catch {
            return .json(["error": .string(error.localizedDescription)] as JSONValue, status: 422)
        }
    }
}
