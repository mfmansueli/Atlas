//
//  MCPPromotedPicture.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// The picture an assistant names by `fileId`, with the checks every tool
/// makes before it takes one: Apple's size and shape were checked when the
/// file was kept, and here the words in it, a price above all.
@MainActor
struct MCPPromotedPicture {
    var uploads = PromotedPictureUploads.shared
    var folder = PromotedPictureFolder.shared
    var reader = PromotedPictureTextCheck.visionReader

    static let argument = MCPToolDefinition.string(
        "The picture's fileId, from render_promoted_picture or from get_promoted_purchases' promotedPictureUploadURL (curl --data-binary)."
    )

    enum Outcome {
        case file(PromotedPictureFile)
        case refused(String)
    }

    func picture(id: String, app: StoreApp) async -> Outcome {
        guard let file = uploads.file(id: id, appID: app.id),
              let image = folder.file(id: file.id, appID: app.id).flatMap({ ScreenshotPNG.image($0.data) })
        else {
            return .refused(
                "Atlas has no picture “\(id)” for \(app.name). Draw one with render_promoted_picture, or send the file to "
                    + "promotedPictureUploadURL from get_promoted_purchases, and use the fileId it returns."
            )
        }
        if let refusal = await refusal(for: image, app: app) { return .refused(refusal) }
        return .file(file)
    }

    /// Why the words in the picture refuse it; nil when none do.
    func refusal(for image: CGImage, app: StoreApp) async -> String? {
        guard let lines = await reader(image) else { return nil }
        return PromotedPictureTextCheck.refusal(for: PromotedPictureTextCheck.findings(in: lines, appName: app.name))
    }

    static func uploadLink(app: StoreApp, port: UInt16, uploads: PromotedPictureUploads) -> JSONValue {
        .string(MCPEndpoint.promotedPictureUploadURL(port: port, token: uploads.token, appID: app.id))
    }
}
