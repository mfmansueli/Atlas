//
//  ProposeAppPriceTool.swift
//  Atlas
//

import Foundation

/// `propose_app_price`: the app's own price in a base territory, one of
/// Apple's price points there, queued in Review & Push as the assistant's
/// "Set up the app’s price" (or "Change the app’s price"), like Add
/// Pricing… queues it, from now or from a later day. Apple equalizes every
/// other territory without a price set by hand. It also takes back what's
/// scheduled in a territory, like the card's Cancel.
struct ProposeAppPriceTool: MCPTool {
    var now: () -> Date = { .now }

    let definition = MCPToolDefinition(
        name: "propose_app_price",
        title: "Propose the app's price",
        description: """
        Proposes what an app itself costs to download: price in the base territory's currency (0 or "free" for \
        Free), one of Apple's price points there (get_app_price_and_availability with territory lists them), and \
        territory, the base territory (the current one, else USA). Every other territory gets Apple's equalized \
        price, except those with a price set by hand, which keep it. It's queued in Review & Push (status "queued") \
        and starts when the person pushes, or on startDate: people pay today's price until then. A first price or a \
        new base territory can't start later. It takes the place of what's scheduled in the base from that day on \
        (get_app_price_and_availability lists it in scheduled). To take a scheduled price back, send \
        cancelScheduledIn with its territory and no price. A price that isn't a point is \
        refused with the nearest ones; "unchanged" means it's already the price. A paid price needs the Paid \
        Applications agreement, which Atlas can't check: say so in reason when the app wasn't paid before. Give \
        a reason and evidence (e.g. the project's paywall or a README).
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "price": ["type": ["number", "string"], "description": "e.g. 2.99, or 0 / \"free\"."],
                "territory": MCPToolDefinition.string("The base territory, e.g. USA or US."),
                "startDate": MCPPriceStart.property,
                "cancelScheduledIn": MCPToolDefinition.string("Instead of price: the territory whose scheduled price goes, so today's stays, e.g. USA."),
                "reason": MCPToolDefinition.why("Why this price, in a sentence the person can check."),
                "evidence": ["type": "array", "items": ["type": "string"], "description": "e.g. README.md:12 — “Free with Pro upgrade”"],
            ]),
            required: ["appId"]
        ),
        proposalKind: .prices
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let sale = try await MCPAppPriceAvailability.load(app: arguments.string("appId"), in: context.workspace)
        if let code = try arguments.optionalString("cancelScheduledIn") {
            return try await cancelScheduled(in: code, sale: sale, arguments: arguments, context: context)
        }
        let start = try MCPPriceStart.read(arguments, today: now())
        guard let value = arguments.values["price"], let price = MCPAppPriceAvailability.price(from: value) else {
            throw MCPToolError.invalidArgument(name: "price", expected: String(localized: "a price such as 2.99, or 0 for Free"))
        }
        let state = try await sale.price()
        let territories = try await sale.territories()
        let code = try arguments.optionalString("territory") ?? state.current?.baseTerritoryID ?? AppTerritory.unitedStates.id
        guard let territoryID = MCPAppPriceAvailability.territoryID(matching: code, among: territories.map(\.id)) else {
            throw MCPToolError.invalidArgument(name: "territory", expected: String(localized: "a territory code such as USA or US"))
        }
        let ladder = try await sale.ladder(in: territoryID)
        let territory = AppTerritory(id: territoryID, currencyCode: ladder.currencyCode)
        let target = "\(sale.app.name) · App price · \(territory.name)"
        guard let point = ladder.point(at: price) else {
            let nearest = MCPAppPriceAvailability.points(in: ladder, around: price).map { MCPPriceValue.json($0.customerPrice) }
            let reason = String(localized: "Apple has no \(AppPriceText.price(price, currencyCode: ladder.currencyCode)) price in \(territory.name).")
            return .refused(reason, target: target, details: ["nearest": .array(nearest)])
        }
        if let refusal = startRefusal(start, in: territoryID, state: state, app: sale.app) { return .refused(refusal, target: target) }
        if let current = state.current, current.baseTerritoryID == territoryID, current.point?.customerPrice == point.customerPrice,
           current.scheduledText(in: territoryID) == nil
        {
            return MCPToolOutcome(result: ["status": "unchanged"], isError: false, logLines: [.init(target: target, outcome: .read)])
        }
        if let refusal = queuedRefusal(sale, source: context.source) { return .refused(refusal, target: target) }
        let reason = try MCPAppPriceAvailability.reason(arguments)
        let evidence = try arguments.optionalStrings("evidence") ?? []
        let layers = try arguments.layers()
        let change = AppPriceChangeBuilder(app: sale.app).change(
            point: point, in: territory, from: start.day, replacing: state, source: context.source, reason: reason, evidence: evidence, at: now()
        )
        sale.queue.upsert(change)
        sale.queue.attach(layers, to: change.id)
        return queued(change, startDay: start.day, isPaid: point.customerPrice > 0, target: target)
    }

    // MARK: - Private

    /// Takes back what's scheduled in one territory.
    private func cancelScheduled(
        in code: String, sale: MCPAppPriceAvailability, arguments: MCPToolArguments, context: MCPToolContext
    ) async throws -> MCPToolOutcome {
        let current = try await sale.price().current
        let scheduled = current?.scheduledTerritoryIDs ?? []
        let target = "\(sale.app.name) · App price"
        guard let current, let territoryID = MCPAppPriceAvailability.territoryID(matching: code, among: scheduled) else {
            let reason = scheduled.isEmpty
                ? String(localized: "\(sale.app.name) has no scheduled price to take back.", comment: "kind:error")
                : String(localized: "No app price is scheduled in \(code), only in \(scheduled.formatted(.list(type: .and))).", comment: "kind:error")
            return .refused(reason, target: target)
        }
        if let refusal = queuedRefusal(sale, source: context.source) { return .refused(refusal, target: target) }
        let builder = AppPriceChangeBuilder(app: sale.app)
        let reason = try MCPAppPriceAvailability.reason(arguments)
        let layers = try arguments.layers()
        guard let change = builder.keepingToday(in: territoryID, of: current, source: context.source, reason: reason, at: now()) else {
            return .read(["status": "unchanged"], target: target)
        }
        sale.queue.upsert(change)
        sale.queue.attach(layers, to: change.id)
        return queued(change, startDay: nil, isPaid: false, target: target)
    }

    /// Why the price can't start on that day.
    private func startRefusal(_ start: MCPPriceStart, in territoryID: String, state: AppPriceState, app: StoreApp) -> String? {
        guard start.day != nil else { return nil }
        guard AppPriceChangeBuilder.canSchedule(in: territoryID, replacing: state) else {
            return state.current?.point == nil
                ? String(localized: "\(app.name) has no price yet, so its first one can’t start later. Leave startDate out.", comment: "kind:error")
                : String(localized: "A new base country or region can’t start later. Leave startDate out.", comment: "kind:error")
        }
        return start.refusal(today: now())
    }

    /// A price somebody else queued stays.
    private func queuedRefusal(_ sale: MCPAppPriceAvailability, source: ChangeSource) -> String? {
        guard let queued = AppPriceChangeBuilder.queued(in: sale.queue, appID: sale.app.id), queued.source != source else { return nil }
        return String(localized: "\(queued.source.title) already queued a price for \(sale.app.name) in Review & Push.")
    }

    private func queued(_ change: PendingChange, startDay: String?, isPaid: Bool, target: String) -> MCPToolOutcome {
        var result: [String: JSONValue] = [
            "status": "queued",
            "changeId": .string(change.id),
            "value": .string(change.newValue),
            "note": .string(isPaid
                ? String(localized: "It waits in Review & Push until the person pushes. A paid price needs the Paid Applications agreement.")
                : String(localized: "It waits in Review & Push until the person pushes.")),
        ]
        if let startDay { result["startDate"] = .string(startDay) }
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }
}
