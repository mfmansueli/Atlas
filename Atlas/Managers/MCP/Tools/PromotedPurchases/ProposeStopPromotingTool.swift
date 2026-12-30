//
//  ProposeStopPromotingTool.swift
//  Atlas
//

import Foundation

/// `propose_stop_promoting`: asks the person to stop promoting a purchase.
/// It waits under Pricing → Promoted; nothing is pushed.
struct ProposeStopPromotingTool: MCPTool {
    var support = PromotedAppSupportStore.shared
    var ledger = PromotedPictureLedger.shared

    let definition = MCPToolDefinition(
        name: "propose_stop_promoting",
        title: "Propose to stop promoting a purchase",
        description: """
        Suggests to stop promoting a purchase: it leaves App Store search and the app's page, and people can still buy it \
        in the app. It waits under Pricing → Promoted (status "suggested") until the person accepts it, and then in Review & \
        Push. Refused when it isn't promoted; "unchanged" when stopping it already waits. One that was only added in \
        Review & Push is taken back by the person, or with withdraw_changes when you proposed it. Nothing is pushed.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "productId": MCPToolDefinition.string("The purchase's product ID or name, from get_promoted_purchases' promoted."),
                "why": MCPToolDefinition.why("Why stop, e.g. “2 of 340 sales in 90 days came from the App Store.”"),
            ]),
            required: ["appId", "productId", "why"]
        ),
        proposalKind: .prices
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let promoted = try await PromotedMCPContext.load(app: arguments.string("appId"), in: context.workspace, support: support, ledger: ledger)
        let product = try promoted.prices.requireProduct(arguments.string("productId"))
        let owner = PromotedPurchaseOwner(product: product)
        let target = promoted.target(product)
        guard let promotion = promoted.state.content.promotion(of: owner) else {
            let reason = promoted.state.queued.added.contains(owner)
                ? "“\(product.name)” isn’t promoted yet: it waits in Review & Push. The person can take it back there."
                : "“\(product.name)” isn’t promoted. Read get_promoted_purchases for those that are."
            return .refused(reason, target: target)
        }
        if promoted.state.queued.stopped.contains(owner) {
            return .read(["status": "unchanged", "note": "Stopping it already waits in Review & Push."], target: target)
        }
        if let other = promoted.otherChange(.stop, owner, source: context.source) {
            return .refused("\(other.source.title) already suggested it. The person decides in Pricing → Promoted.", target: target)
        }
        let change = PromotedPurchaseChangeBuilder.stop(
            .init(owner: owner, name: product.name), promotionID: promotion.id, appName: promoted.app.name, appID: promoted.app.id, source: context.source
        )
        try context.workspace.changes.upsert(PromotedPurchaseChangeBuilder.proposed(change, why: arguments.string("why"), layers: arguments.layers()))
        return MCPToolOutcome(result: [
            "status": "suggested", "changeId": .string(change.id), "showsIn": "Pricing → Promoted", "note": "Nothing was sent.",
        ], isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }
}
