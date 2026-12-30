//
//  ProposePromotedPurchaseTool.swift
//  Atlas
//

import Foundation

/// `propose_promoted_purchase`: asks the person to promote one of the app's
/// purchases, with its picture. It waits as a suggestion under Pricing →
/// Promoted; nothing is pushed.
struct ProposePromotedPurchaseTool: MCPTool {
    var support = PromotedAppSupportStore.shared
    var ledger = PromotedPictureLedger.shared
    var picture = MCPPromotedPicture()

    let definition = MCPToolDefinition(
        name: "propose_promoted_purchase",
        title: "Propose a promoted purchase",
        description: """
        Suggests promoting a subscription or in-app purchase: people see it in App Store search and on the app's page and can buy it \
        before opening the app. It waits under Pricing → Promoted (status "suggested") until the person accepts it, and \
        then in Review & Push. Refused, with how to fix it, when Apple hasn't approved the purchase, it's promoted \
        already, 20 are promoted, the picture isn't one Apple takes, or another promoted purchase uses the same picture. \
        Send the picture's fileId (render_promoted_picture); leave it out only when the purchase has a picture in App Store \
        Connect. Read get_promoted_purchases first: when its appSupport says the code is missing, say so to the person.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "productId": MCPToolDefinition.string("The purchase's product ID or name, from get_promoted_purchases' canAdd."),
                "fileId": MCPPromotedPicture.argument,
                "why": MCPToolDefinition.why("Why promote it, e.g. “7 of 10 people who pay pick the annual plan.”"),
            ]),
            required: ["appId", "productId", "why"]
        ),
        proposalKind: .prices
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let promoted = try await PromotedMCPContext.load(app: arguments.string("appId"), in: context.workspace, support: support, ledger: ledger)
        let product = try promoted.prices.requireProduct(arguments.string("productId"))
        let target = promoted.target(product)
        let link: [String: JSONValue] = [
            "promotedPictureUploadURL": MCPPromotedPicture.uploadLink(app: promoted.app, port: context.port, uploads: picture.uploads),
        ]
        let owner = PromotedPurchaseOwner(product: product)
        if let refusal = Self.refusal(product, owner: owner, in: promoted, source: context.source) { return .refused(refusal, target: target) }

        var file: PromotedPictureFile?
        if let id = try arguments.optionalString("fileId") {
            switch await picture.picture(id: id, app: promoted.app) {
            case let .refused(reason): return .refused(reason, target: target, details: link)
            case let .file(found): file = found
            }
            if let file, let other = promoted.state.owner(usingPictureWith: file.checksum, except: owner) {
                return .refused("“\(promoted.name(of: other))” has this picture. Apple wants a different one for each purchase.", target: target, details: link)
            }
        } else {
            let versions = try await context.workspace.services.promotedPurchases.versions(of: [owner])
            guard PurchaseVersionHistory(versions[owner.key] ?? []).newestPicture != nil else {
                return .refused(
                    "“\(product.name)” has no picture yet. Make one with render_promoted_picture and send its fileId.", target: target, details: link
                )
            }
        }
        let change = PromotedPurchaseChangeBuilder.add(
            .init(owner: owner, name: product.name), picture: file, appID: promoted.app.id, source: context.source, folder: picture.folder
        )
        try context.workspace.changes.upsert(PromotedPurchaseChangeBuilder.proposed(
            change, why: arguments.string("why"), layers: arguments.layers()
        ))
        var result: [String: JSONValue] = [
            "status": "suggested",
            "changeId": .string(change.id),
            "showsIn": "Pricing → Promoted",
            "note": "The person accepts it, pushes, and submits the picture for review. Nothing was sent.",
        ]
        if promoted.support.isMissing || promoted.support == .unknown { result["appSupport"] = PromotedMCPJSON.support(promoted.support) }
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }

    private static func refusal(
        _ product: PricingProduct, owner: PromotedPurchaseOwner, in context: PromotedMCPContext, source: ChangeSource
    ) -> String? {
        if !product.canBePromoted {
            return "Apple hasn’t approved “\(product.name)” yet (\(product.reviewState)). It can be promoted once App Review approves it."
        }
        if context.state.content.promotion(of: owner) != nil {
            return "“\(product.name)” is promoted already. Change its picture with propose_promoted_picture or its place with propose_promoted_order."
        }
        if let other = context.otherChange(.add, owner, source: source) {
            return other.source.isAssistant
                ? "\(other.source.title) already suggested promoting “\(product.name)”. The person decides in Pricing → Promoted."
                : "“\(product.name)” already waits in Review & Push. The person can change its picture in Pricing → Promoted."
        }
        if context.state.isFull {
            return "\(PromotedPurchase.limit) purchases are promoted, the most Apple takes. Propose stopping one first with propose_stop_promoting."
        }
        return nil
    }
}
