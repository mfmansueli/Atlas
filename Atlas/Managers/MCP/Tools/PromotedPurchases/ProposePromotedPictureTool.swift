//
//  ProposePromotedPictureTool.swift
//  Atlas
//

import Foundation

/// `propose_promoted_picture`: a picture for a purchase. While the person
/// waits for pictures to choose from (Make the Picture…) it joins them;
/// otherwise it's a suggestion to replace the one a promoted purchase has.
struct ProposePromotedPictureTool: MCPTool {
    var support = PromotedAppSupportStore.shared
    var ledger = PromotedPictureLedger.shared
    var picture = MCPPromotedPicture()
    var studio = PromotedPictureStudio.shared
    var now: @Sendable () -> Date = { .now }

    let definition = MCPToolDefinition(
        name: "propose_promoted_picture",
        title: "Propose a promoted purchase's picture",
        description: """
        Sends a picture for a promoted purchase (a fileId from render_promoted_picture). When the person asked for pictures \
        with Make the Picture… it joins the ones they choose from (status "arrived"; send 3 different ideas, one call \
        each). Otherwise it suggests replacing the promoted purchase's picture (status "suggested"), and waits under \
        Pricing → Promoted. The one on the App Store stays until Apple approves the new one. Refused when Apple \
        wouldn't take it: not 1024 × 1024, transparent, rounded corners, or a price, an offer or the word free in it. \
        Nothing is pushed.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "productId": MCPToolDefinition.string("The purchase's product ID or name, from get_promoted_purchases."),
                "fileId": MCPPromotedPicture.argument,
                "idea": MCPToolDefinition.string("What it shows, in at most 8 words, e.g. “A journal under a night sky”."),
                "why": MCPToolDefinition.why("Optional: why replace the current one, e.g. “It looks like the app icon in search.”"),
            ]),
            required: ["appId", "productId", "fileId", "idea"]
        ),
        proposalKind: .artwork
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let promoted = try await PromotedMCPContext.load(app: arguments.string("appId"), in: context.workspace, support: support, ledger: ledger)
        let app = promoted.app
        let product = try promoted.prices.requireProduct(arguments.string("productId"))
        let owner = PromotedPurchaseOwner(product: product)
        let target = promoted.target(product)
        let idea = try arguments.string("idea")
        if let refusal = AssistantTextLimits.titleRefusal(idea, field: "idea") { return .refused(refusal, target: target) }
        let file: PromotedPictureFile
        switch try await picture.picture(id: arguments.string("fileId"), app: app) {
        case let .refused(reason):
            return .refused(reason, target: target, details: [
                "promotedPictureUploadURL": MCPPromotedPicture.uploadLink(app: app, port: context.port, uploads: picture.uploads),
            ])
        case let .file(found):
            file = found
        }
        if let other = promoted.state.owner(usingPictureWith: file.checksum, except: owner) {
            return .refused("“\(promoted.name(of: other))” has this picture. Apple wants a different one for each purchase.", target: target)
        }
        let key = PromotedPictureRun.Key(appID: app.id, owner: owner)
        if studio.add(PromotedPictureProposal(file: file, idea: idea, arrivedAt: now()), to: key), let run = studio.runs[key] {
            let left = max(0, PromotedPictureRun.expectedCount - run.pictures.count)
            return MCPToolOutcome(result: [
                "status": "arrived",
                "pictures": .int(run.pictures.count),
                "left": .int(left),
                "note": .string(left == 0 ? "The person picks one in Pricing → Promoted. You're done." : "Send \(left) more, each a different idea."),
            ], isError: false, logLines: [.init(target: target, outcome: .proposed)])
        }
        guard promoted.state.content.promotion(of: owner) != nil else {
            let reason = promoted.state.queued.added.contains(owner)
                ? "“\(product.name)” already waits in Review & Push with a picture. The person can change it in Pricing → Promoted."
                : "“\(product.name)” isn’t promoted. Suggest it with propose_promoted_purchase and this fileId."
            return .refused(reason, target: target)
        }
        if promoted.state.queued.stopped.contains(owner) {
            return .refused("The person is about to stop promoting “\(product.name)”.", target: target)
        }
        if let other = promoted.otherChange(.picture, owner, source: context.source) {
            return .refused("\(other.source.title) already has a new picture for “\(product.name)” in Review & Push.", target: target)
        }
        let change = PromotedPurchaseChangeBuilder.picture(
            file, for: .init(owner: owner, name: product.name), replacesLive: promoted.state.status(of: owner).isLive, appID: app.id,
            source: context.source, folder: picture.folder
        )
        try context.workspace.changes.upsert(PromotedPurchaseChangeBuilder.proposed(
            change, why: arguments.optionalString("why") ?? idea, layers: arguments.layers()
        ))
        return MCPToolOutcome(result: [
            "status": "suggested",
            "changeId": .string(change.id),
            "showsIn": "Pricing → Promoted",
            "note": "The one on the App Store stays until Apple approves this one. Nothing was sent.",
        ], isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }
}
