//
//  ProposeSubscriptionLevelsTool.swift
//  Atlas
//

import Foundation

/// `propose_subscription_levels`: another order of plans in a subscription
/// group, as Order of Plans in Pricing sets it. Queued as one change per
/// group; a new subscription that waits in Review & Push takes its level
/// along in its own.
struct ProposeSubscriptionLevelsTool: MCPTool {
    /// The arguments, typed apart so the definition type-checks quickly.
    private static let properties: [String: JSONValue] = MCPToolDefinition.withConfidence([
        "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
        "group": MCPToolDefinition.string("The subscription group's id or reference name, from get_subscriptions."),
        "levels": [
            "type": "array",
            "description": "The plans to move. Plans left out stay at their level.",
            "items": [
                "type": "object",
                "properties": [
                    "productId": MCPToolDefinition.string("The subscription's Apple ID, product ID or name, queued ones too."),
                    "level": ["type": "integer", "minimum": 1, "description": "1 is the highest: the plan that offers the most."],
                ],
                "required": ["productId", "level"],
            ],
        ],
        "evidence": [
            "type": "array",
            "items": ["type": "string"],
            "description": "Where the project says which plan offers more, e.g. Store/Plans.swift:20 — Pro unlocks what Plus doesn't.",
        ],
    ])

    let definition = MCPToolDefinition(
        name: "propose_subscription_levels",
        title: "Propose the order of plans",
        description: """
        Proposes the level of plans in a subscription group (get_subscriptions' level; 1 offers the most). The order \
        decides what a switch is: to a higher level it's an upgrade, which starts right away with unused time \
        refunded; to a lower one a downgrade, at the next renewal; at the same level a crossgrade, right away \
        for the same duration and else at the next renewal. Plans with the same content for another duration \
        share a level. Refused with the reasons (status "refused") for a level out of range or one left without a \
        plan. An accepted proposal is queued as one change for the group (status "queued"); proposing again \
        replaces it. Nothing reaches App Store Connect until the person pushes.
        """,
        inputSchema: MCPToolDefinition.schema(Self.properties, required: ["appId", "group", "levels"]),
        proposalKind: .prices
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let catalog = try await MCPPriceCatalog.load(app: arguments.string("appId"), in: context.workspace)
        let queue = context.workspace.changes
        let group = try Self.group(arguments.string("group"), in: catalog)
        let levels = SubscriptionLevels.make(group: group, in: queue, appID: catalog.app.id)
        let target = "\(catalog.app.name) · \(group.name)"
        let entries = try Self.entries(arguments)
        var wanted = Dictionary(uniqueKeysWithValues: levels.plans.compactMap { plan in plan.level.map { (plan.id, $0) } })
        var reasons: [String] = []
        for entry in entries {
            guard let plan = Self.plan(entry.plan, in: levels) else {
                reasons.append(String(localized: "\(group.name) has no plan “\(entry.plan)”. Use get_subscriptions."))
                continue
            }
            wanted[plan.id] = entry.level
        }
        let id = SubscriptionLevelsChangeBuilder.changeID(groupID: group.id)
        if let queued = queue.change(id: id), queued.source != .assistant(client: context.clientName) {
            reasons.append(String(localized: "\(queued.source.title) already changed the order of plans in \(group.name). It waits in Review & Push."))
        }
        reasons += levels.problems(for: wanted).map(\.message)
        if reasons.isEmpty, levels.plans.allSatisfy({ wanted[$0.id] == $0.level }) {
            reasons.append(String(localized: "The plans in \(group.name) are at these levels already."))
        }
        guard reasons.isEmpty else {
            return .refused(reasons.joined(separator: " "), target: target, details: ["group": .string(group.name)])
        }
        let layers = try arguments.layers()
        let evidence = try arguments.optionalStrings("evidence") ?? []
        let written = SubscriptionLevelsQueue(app: catalog.app, queue: queue).write(
            wanted, in: levels, source: .assistant(client: context.clientName), evidence: evidence
        )
        if let layers, written.contains(id) { queue.attach(layers, to: id) }
        let result: JSONValue = [
            "status": "queued",
            "changeIds": .array(written.map { .string($0) }),
            "group": .string(group.name),
            "levels": .array(levels.plans.map { plan in
                [
                    "productId": .string(plan.productID),
                    "was": plan.current.map { .int($0) } ?? .null,
                    "level": wanted[plan.id].map { .int($0) } ?? .null,
                ]
            }),
            "subscribers": .string(SubscriptionLevelText.subscribers),
        ]
        return MCPToolOutcome(result: result, isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }

    private static func group(_ identifier: String, in catalog: MCPPriceCatalog) throws -> PricingProductGroup {
        let wanted = NewSubscription.trimmed(identifier).lowercased()
        let groups = catalog.catalog.groups.filter { !$0.isInAppPurchases }
        if let group = groups.first(where: { $0.id.lowercased() == wanted || $0.name.lowercased() == wanted }) { return group }
        let names = groups.map(\.name).formatted(.list(type: .or))
        throw MCPToolError.notFound(
            groups.isEmpty
                ? String(localized: "\(catalog.app.name) has no subscription groups.")
                : String(localized: "\(catalog.app.name) has no subscription group “\(identifier)”. Its groups are \(names).")
        )
    }

    private static func plan(_ identifier: String, in levels: SubscriptionLevels) -> SubscriptionLevelPlan? {
        let wanted = NewSubscription.trimmed(identifier).lowercased()
        return levels.plans.first { plan in
            [plan.id, plan.productID, plan.name].contains { $0.lowercased() == wanted }
        }
    }

    private static func entries(_ arguments: MCPToolArguments) throws -> [(plan: String, level: Int)] {
        let entries = try arguments.optionalArray("levels") ?? []
        let expected = String(localized: "a list of {productId, level} objects, level a whole number from 1")
        guard !entries.isEmpty else { throw MCPToolError.invalidArgument(name: "levels", expected: expected) }
        return try entries.map { entry in
            guard let plan = entry["productId"]?.stringValue, let level = entry["level"]?.intValue else {
                throw MCPToolError.invalidArgument(name: "levels", expected: expected)
            }
            return (plan, level)
        }
    }
}
