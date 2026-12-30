//
//  GetPromotedPurchasesTool.swift
//  Atlas
//

import Foundation

/// `get_promoted_purchases`: the purchases people can buy from App Store
/// search and the app's page, in their order, with where each stands, what
/// else could be promoted, and what a picture has to be.
struct GetPromotedPurchasesTool: MCPTool {
    var support = PromotedAppSupportStore.shared
    var ledger = PromotedPictureLedger.shared
    var uploads = PromotedPictureUploads.shared
    var images = RemoteImageCache.shared

    /// The longer side of the pictures the assistant gets back.
    static let previewPixels = 256
    static let maximumPreviews = 6

    let definition = MCPToolDefinition(
        name: "get_promoted_purchases",
        title: "Get promoted purchases",
        description: """
        Reads an app's promoted purchases: subscriptions and in-app purchases people can buy from App Store search and \
        the app's page before opening the app. Returns `promoted` in the order people see it (name, productId, status: \
        notPushed, inReview, readyToSubmit, onAppStore, approved, rejected, needsPicture, waitingForApp or leaving, what it means, \
        and the picture's name), `canAdd` (the app's other purchases, and whether Apple has approved them), `limit` (20), \
        `appSupport` (whether the app's code can finish a purchase made on the App Store), `proposals` already \
        waiting, promotedPictureUploadURL (send a JPG or PNG with curl --data-binary '@picture.png' '<link>?name=picture.png') \
        and the picture's rules. With includePictures: true, the current pictures come back too, in the same order. A \
        rejected picture has no reason in the API: ask the person for Apple's message, never guess it. Use it before \
        propose_promoted_purchase, propose_promoted_picture, propose_promoted_order and propose_stop_promoting.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "includePictures": ["type": "boolean", "description": "Also return the current pictures, up to 6. Default false."],
            ],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let promoted = try await PromotedMCPContext.load(app: arguments.string("appId"), in: context.workspace, support: support, ledger: ledger)
        let state = promoted.state
        let order = state.order
        let others = promoted.prices.catalog.products.filter { !state.isPromoted(PromotedPurchaseOwner(product: $0)) }
        var result: [String: JSONValue] = [
            "appId": .string(promoted.app.id),
            "app": .string(promoted.app.name),
            "limit": .int(PromotedPurchase.limit),
            "promoted": .array(state.rows.map { owner in
                PromotedMCPJSON.row(owner, position: order.firstIndex(of: owner).map { $0 + 1 }, in: promoted)
            }),
            "canAdd": .array(others.map(PromotedMCPJSON.candidate)),
            "orderWaitsInReviewAndPush": .bool(state.queued.order != nil),
            "proposals": .array(state.queued.proposals.map { ["changeId": .string($0.id), "title": .string($0.creation?.title ?? $0.title)] }),
            "appSupport": PromotedMCPJSON.support(promoted.support),
            "promotedPictureUploadURL": MCPPromotedPicture.uploadLink(app: promoted.app, port: context.port, uploads: uploads),
            "pictureRules": .array(PromotedPicturePrompt.rules.map { .string($0) }),
            "pictureDirection": .array(PromotedPicturePrompt.direction.map { .string($0) }),
        ]
        var outcome = MCPToolOutcome.read(.object(result), target: promoted.target)
        if try arguments.optionalBool("includePictures") ?? false {
            let pictures = await pictures(of: state)
            result["pictures"] = .array(pictures.map { .string(promoted.name(of: $0.owner)) })
            outcome.result = .object(result)
            outcome.images = pictures.map { MCPToolOutcome.ImageContent(data: $0.jpeg, mimeType: "image/jpeg") }
        }
        return outcome
    }

    /// The pictures App Store Connect has, first to last.
    private func pictures(of state: PromotedPurchasesState) async -> [(owner: PromotedPurchaseOwner, jpeg: Data)] {
        var result: [(owner: PromotedPurchaseOwner, jpeg: Data)] = []
        for owner in state.rows where result.count < Self.maximumPreviews {
            guard let url = state.content.history(of: owner).newestPicture?.url(side: Self.previewPixels),
                  let image = await images.image(for: url, maxPixelSize: Self.previewPixels),
                  let jpeg = InAppEventArtworkInspector.jpeg(image, maxPixel: Self.previewPixels)
            else { continue }
            result.append((owner, jpeg))
        }
        return result
    }
}
