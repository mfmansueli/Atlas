//
//  ProposePromotedOrderTool.swift
//  Atlas
//

import Foundation

/// `propose_promoted_order`: suggests the order people see the promoted
/// purchases in. It waits under Pricing → Promoted; nothing is pushed.
struct ProposePromotedOrderTool: MCPTool {
    var support = PromotedAppSupportStore.shared
    var ledger = PromotedPictureLedger.shared

    let definition = MCPToolDefinition(
        name: "propose_promoted_order",
        title: "Propose the promoted purchases' order",
        description: """
        Suggests the order people see the app's promoted purchases in, on the app's page and in search. Name every one of \
        them, first to last, those waiting in Review & Push too (get_promoted_purchases' promoted, without the leaving ones). \
        It waits under Pricing → Promoted (status "suggested") until the person accepts it, and then in Review & Push as one \
        change. Refused when one is missing, unknown or named twice; "unchanged" when it's the order they have. Nothing \
        is pushed.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "productIds": [
                    "type": "array", "items": ["type": "string"],
                    "description": "Every promoted purchase's product ID or name, first to last.",
                ],
                "why": MCPToolDefinition.why("Why this order, e.g. “Annual brings 3 times what Monthly does.”"),
            ]),
            required: ["appId", "productIds", "why"]
        ),
        proposalKind: .prices
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let promoted = try await PromotedMCPContext.load(app: arguments.string("appId"), in: context.workspace, support: support, ledger: ledger)
        let target = promoted.target
        let current = promoted.state.order
        var owners: [PromotedPurchaseOwner] = []
        for identifier in try arguments.optionalStrings("productIds") ?? [] {
            let owner = try PromotedPurchaseOwner(product: promoted.prices.requireProduct(identifier))
            guard current.contains(owner) else {
                return .refused("“\(promoted.name(of: owner))” isn’t promoted. Suggest it first with propose_promoted_purchase.", target: target)
            }
            guard !owners.contains(owner) else { return .refused("“\(promoted.name(of: owner))” is named twice.", target: target) }
            owners.append(owner)
        }
        let missing = current.filter { !owners.contains($0) }
        guard missing.isEmpty else {
            let names = missing.map(promoted.name(of:)).formatted(.list(type: .and))
            return .refused("Name every promoted purchase: \(names) is missing.", target: target)
        }
        guard owners != current else {
            return .read(["status": "unchanged", "note": "They're in this order already."], target: target)
        }
        if let other = promoted.otherChange(.order, source: context.source) {
            return .refused("\(other.source.title) already has a new order in Review & Push. The person can change it in Pricing → Promoted.", target: target)
        }
        let change = PromotedPurchaseChangeBuilder.order(
            owners.map(promoted.purchase), before: promoted.state.orderBefore.map(promoted.purchase), appID: promoted.app.id, source: context.source
        )
        try context.workspace.changes.upsert(PromotedPurchaseChangeBuilder.proposed(change, why: arguments.string("why"), layers: arguments.layers()))
        return MCPToolOutcome(result: [
            "status": "suggested", "changeId": .string(change.id), "showsIn": "Pricing → Promoted",
            "order": .array(owners.map { .string(promoted.name(of: $0)) }), "note": "Nothing was sent.",
        ], isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }
}
