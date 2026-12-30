//
//  RenderPromotedPictureTool.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// `render_promoted_picture`: draws a promoted purchase's 1024 × 1024
/// picture from an HTML page, or checks one sent to the upload link, and
/// returns it as the App Store shows it: large and small. Nothing is
/// queued.
struct RenderPromotedPictureTool: MCPTool {
    var picture = MCPPromotedPicture()
    /// Draws a page; tests give their own.
    var render: @MainActor (ArtworkWebRequest) async throws -> CGImage = { try await ArtworkWebRenderer.shared.render($0).image }

    /// The two sizes the assistant gets back: the picture, and how it reads
    /// in a list.
    static let previewSides = [768, 128]
    static let maximumBase64Bytes = 24 * 1024 * 1024

    let definition = MCPToolDefinition(
        name: "render_promoted_picture",
        title: "Render a promoted purchase's picture",
        description: """
        Makes or checks the 1024 × 1024 picture of a promoted purchase. Give exactly one of: `html`, a full HTML page \
        with inline CSS and SVG drawn at 1024 × 1024 (scripts don't run); `fileId`, a JPG or PNG sent to \
        promotedPictureUploadURL from get_promoted_purchases; or `imageBase64`, a JPG or PNG under 24 MB. Refused when Apple \
        would refuse it: another size, transparent parts, rounded corners, colors for print, or a price, an offer or the \
        word free drawn in it (the App Store writes the name and price itself). Returns a `fileId` for \
        propose_promoted_purchase or propose_promoted_picture, and the picture large and as small as a list shows it: look \
        at both before proposing it. Rules: \(PromotedPicturePrompt.rules.joined(separator: " ")) Nothing is queued.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "html": MCPToolDefinition.string("A full HTML page, 1024 × 1024 CSS pixels, no words in it."),
                "fileId": MCPToolDefinition.string("A file sent to promotedPictureUploadURL, or one this tool returned."),
                "imageBase64": MCPToolDefinition.string("A JPG or PNG, base64-encoded."),
                "fileName": MCPToolDefinition.string("The name Apple gets, e.g. annual.png."),
            ],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let target = "\(app.name) · Promoted purchase picture"
        let link: [String: JSONValue] = ["promotedPictureUploadURL": MCPPromotedPicture.uploadLink(app: app, port: context.port, uploads: picture.uploads)]
        do {
            guard let file = try await file(arguments, app: app) else {
                return .refused("Give exactly one of html, fileId and imageBase64.", target: target, details: link)
            }
            guard let data = picture.folder.file(id: file.id, appID: app.id)?.data, let image = ScreenshotPNG.image(data) else {
                return .refused("Atlas has no picture “\(file.id)” for \(app.name): send it to the upload link first.", target: target, details: link)
            }
            if let refusal = await picture.refusal(for: image, app: app) { return .refused(refusal, target: target, details: link) }
            picture.uploads.add(file, appID: app.id)
            let result: JSONValue = [
                "fileId": .string(file.id),
                "fileName": .string(file.fileName),
                "pixelSize": "1024 × 1024",
                "images": "the picture, then as small as a list shows it",
                "check": .string(PromotedPicturePrompt.selfCheck),
                "then": "propose_promoted_purchase, or propose_promoted_picture for one that's promoted or that the person asked pictures for",
            ]
            let images = Self.previewSides.compactMap { side in
                InAppEventArtworkInspector.jpeg(image, maxPixel: side).map { MCPToolOutcome.ImageContent(data: $0, mimeType: "image/jpeg") }
            }
            return MCPToolOutcome(result: result, isError: false, logLines: [.init(target: target, outcome: .read)], images: images)
        } catch let problem as PromotedPictureProblem {
            return .refused(problem.localizedDescription, target: target, details: link)
        }
    }

    /// The file to look at, kept in Atlas's folder; nil unless one source
    /// was given.
    private func file(_ arguments: MCPToolArguments, app: StoreApp) async throws -> PromotedPictureFile? {
        let html = try arguments.optionalString("html")
        let fileID = try arguments.optionalString("fileId")
        let base64 = try arguments.optionalString("imageBase64")
        guard [html, fileID, base64].compactMap(\.self).count == 1 else { return nil }
        let name = try arguments.optionalString("fileName")
        if let html {
            let image = try await render(Self.request(html: html, app: app))
            // The page draws every pixel, so its empty alpha channel goes.
            guard let png = PromotedPictureCheck.flattened(image).flatMap(ScreenshotPNG.data) else {
                throw PromotedPictureProblem.notAnImage(fileName: name ?? "picture.png")
            }
            return try picture.folder.save(png, fileName: name ?? "picture.png", appID: app.id)
        }
        if let base64 {
            guard let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters), !data.isEmpty, data.count <= Self.maximumBase64Bytes else {
                throw MCPToolError.invalidArgument(name: "imageBase64", expected: "a JPG or PNG in base64, under 24 MB")
            }
            return try picture.folder.save(data, fileName: name ?? "picture.png", appID: app.id)
        }
        guard let fileID, let file = picture.uploads.file(id: fileID, appID: app.id) else {
            throw MCPToolError.invalidArgument(name: "fileId", expected: "a fileId from this launch's promotedPictureUploadURL (see get_promoted_purchases)")
        }
        return file
    }

    static func request(html: String, app: StoreApp) -> ArtworkWebRequest {
        var request = ArtworkWebRequest(html: html, kind: .wide, locale: "en-US", isRightToLeft: false, headline: "", appName: app.name)
        request.canvas = PixelSize(width: PromotedPictureCheck.side, height: PromotedPictureCheck.side)
        return request
    }
}
