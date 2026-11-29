//
//  ProposeEndIntroductoryOfferTool.swift
//  Atlas
//

import Foundation

/// `propose_end_introductory_offer`: an assistant ends the introductory
/// offer a subscription has on a day, or deletes it, in every country or
/// region it runs in, as End… and Delete… in Pricing's Offers tab do. It's
/// checked and queued for review. The push sets each territory's end date
/// or deletes it (`IntroductoryOfferRemoval`).
struct ProposeEndIntroductoryOfferTool: MCPTool {
    private static let properties: [String: JSONValue] = MCPToolDefinition.withLayers([
        "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
        "productId": MCPToolDefinition.string("The subscription's product ID (or App Store Connect id), from get_subscriptions."),
        "endDate": MCPToolDefinition.string(
            "The last day new subscribers get the offer, yyyy-MM-dd, today or later. Leave it out to delete the offer instead."
        ),
        "reason": MCPToolDefinition.why("Why, in a sentence the person reads in Review & Push."),
        "evidence": [
            "type": "array",
            "items": ["type": "string"],
            "description": "What it's based on, e.g. Bruma/Paywall/PaywallView.swift:40 — no longer mentions a free trial",
        ],
    ])

    let definition = MCPToolDefinition(
        name: "propose_end_introductory_offer",
        title: "Propose Ending an Introductory Offer",
        description: """
        Proposes ending the introductory offer (a free trial or lower first price) a subscription App Store Connect \
        has: with endDate, new subscribers get it until that day; without it, the offer is deleted. Either way it's \
        every country or region the offer runs in, and people already in the offer keep it. To change the offer's \
        terms, use propose_introductory_offer with replacesExisting instead. A subscription without an introductory \
        offer, or an endDate before today, is refused with the reasons (status "refused"). An accepted proposal is \
        queued for the person to review (status "queued"), and it replaces any other introductory offer change for \
        that subscription. Nothing reaches App Store Connect until they push.
        """,
        inputSchema: MCPToolDefinition.schema(Self.properties, required: ["appId", "productId"]),
        proposalKind: .prices
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let catalog = try await MCPPriceCatalog.load(app: arguments.string("appId"), in: context.workspace)
        let app = catalog.app
        let queue = context.workspace.changes
        let identifier = try arguments.string("productId")
        guard let target = PurchaseSetupTarget.find(identifier, appID: app.id, catalog: catalog.catalog, queue: queue), target.isSubscription else {
            return Self.refused([String(localized: "\(app.name) has no subscription “\(identifier)”, in App Store Connect or Review & Push.")],
                                productID: identifier, target: app.name)
        }
        let logTarget = "\(app.name) · \(target.name)"
        guard case let .existing(product) = target.place else {
            return Self.refused(
                ["It's a new subscription waiting in Review & Push, so it has no introductory offer in App Store Connect yet."],
                productID: target.productID, target: logTarget
            )
        }
        let day = try Self.day(in: arguments)
        var reasons = day.map { NewIntroductoryOffer.endProblems(on: $0) }?.map(\.message) ?? []
        let existing = try? await PurchaseExtrasReader(transport: context.workspace.services.push).extras(for: product).introductorySummary
        if existing == nil { reasons.append(IntroductoryOfferProblem.hasNone.message) }
        let id = IntroductoryOfferChangeBuilder.changeID(appID: app.id, productID: product.productID)
        if let queued = queue.change(id: id), queued.source != context.source {
            reasons.append(String(localized: "\(queued.source.title) already has an introductory offer change for it in Review & Push."))
        }
        guard reasons.isEmpty, let existing else { return Self.refused(reasons, productID: product.productID, target: logTarget) }

        let evidence = try (arguments.optionalStrings("evidence") ?? []) + [arguments.optionalString("reason")].compactMap(\.self)
        let builder = IntroductoryOfferChangeBuilder(app: app)
        let change = if let day {
            builder.ending(existing, on: day, subscription: product, source: context.source, evidence: evidence)
        } else {
            builder.deletion(existing, subscription: product, source: context.source, evidence: evidence)
        }
        queue.upsert(change)
        try queue.attach(arguments.layers(), to: change.id)
        let result: JSONValue = [
            "status": "queued",
            "changeId": .string(change.id),
            "productId": .string(product.productID),
            "offer": .string(existing),
            "change": .string(change.newValue),
            "note": .string(day == nil
                ? "When the person pushes, the offer is deleted in every country or region. People already in it keep it."
                : "When the person pushes, each country or region's offer gets this end date. People already in it keep it."),
        ]
        return MCPToolOutcome(result: result, isError: false, logLines: [.init(target: logTarget, outcome: .proposed)])
    }

    private static func refused(_ reasons: [String], productID: String, target: String) -> MCPToolOutcome {
        let result: JSONValue = ["status": "refused", "productId": .string(productID), "reasons": .array(reasons.map { .string($0) })]
        return MCPToolOutcome(result: result, isError: false, logLines: [.init(target: target, outcome: .refused, reason: reasons.joined(separator: " "))])
    }

    private static func day(in arguments: MCPToolArguments) throws -> Date? {
        guard let text = try arguments.optionalString("endDate"), !text.isEmpty else { return nil }
        guard let day = NewIntroductoryOffer.day(from: text) else {
            throw MCPToolError.invalidArgument(name: "endDate", expected: String(localized: "a day as yyyy-MM-dd"))
        }
        return day
    }
}
