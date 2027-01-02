//
//  MCPServerController+EncryptionDocuments.swift
//  Atlas
//

import Foundation

/// The encryption document upload link: an assistant sends the file with
/// `curl --data-binary`, then names the returned `fileId` as `document` in
/// `propose_export_compliance`. The bytes are kept as sent.
extension MCPServerController {
    func receiveEncryptionDocumentUpload(
        _ request: HTTPRequest,
        uploads: EncryptionDocumentUploads = .shared,
        folder: ReviewerFileFolder = .encryptionDocuments
    ) async -> HTTPResponse {
        guard Self.isLocal(origin: request.header("origin")), Self.isLocal(host: request.header("host")) else {
            return .text(403, "Only clients on this Mac may connect.")
        }
        guard request.method == "POST" || request.method == "PUT" else { return .text(405, headers: ["Allow": "POST, PUT"]) }
        let parts = request.path.dropFirst(MCPEndpoint.encryptionDocumentPath.count).split(separator: "/", omittingEmptySubsequences: true)
        guard parts.count == 2, String(parts[0]) == uploads.token else {
            return .json(["error": "Unknown upload link; call get_export_compliance for this launch's documentUploadURL."] as JSONValue, status: 404)
        }
        guard let name = Self.queryValue("name", in: request.target), !name.isEmpty else {
            return .json(["error": "Add the file's name to the link: ?name=ccats.pdf."] as JSONValue, status: 400)
        }
        guard !request.body.isEmpty else {
            return .json(["error": "The body is empty: send the file's bytes with curl --data-binary @ccats.pdf."] as JSONValue, status: 400)
        }
        guard let workspace else { return .json(["error": "Atlas isn't ready yet; try again."] as JSONValue, status: 503) }
        do {
            let app = try await workspace.app(matching: String(parts[1]).removingPercentEncoding ?? String(parts[1]))
            let file = try folder.keep(request.body, fileName: name, appID: app.id)
            uploads.add(file, appID: app.id)
            let result: JSONValue = [
                "fileId": .string(file.id), "fileName": .string(file.fileName), "then": "propose_export_compliance with this fileId as document",
            ]
            return .json(result)
        } catch {
            return .json(["error": .string(error.localizedDescription)] as JSONValue, status: 422)
        }
    }
}
