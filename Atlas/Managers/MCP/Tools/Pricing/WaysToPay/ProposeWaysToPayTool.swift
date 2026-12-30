//
//  ProposeWaysToPayTool.swift
//  Atlas
//

import Foundation

/// `propose_ways_to_pay` (README-DS §26): suggests paying a year monthly,
/// or lower prices for groups, for one subscription. It shows inside the
/// card it's about in Ways to Pay; the person accepts it there. Nothing is
/// queued or pushed by the assistant.
struct ProposeWaysToPayTool: MCPTool {
    var now: () -> Date = { .now }
    var store: @MainActor () -> WaysToPaySuggestionStore = { .shared }
    var reader: @MainActor (any PushTransport) -> any WaysToPayReading = { WaysToPayReader(transport: $0) }

    let definition = MCPToolDefinition(
        name: "propose_ways_to_pay",
        title: "Suggest a way to pay",
        description: """
        Suggests how people could pay for one subscription, as a card in its Ways to Pay tab with Show Prices, Dismiss \
        and Accept. way is monthly (a 1-year subscription paid every month for 12 months: send monthlyPrice, and \
        territories only when it isn't for everywhere Apple allows) or groups (extra seats cost less: send steps, each \
        {fromSeats, price} with the price of one seat). Prices are in territory; Apple's automatic prices fill in the \
        others. Apple's rules: 12 payments add up to at least the yearly price and at most 1.5 times it, not in the \
        United States or Singapore; up to 4 steps, from 2 seats, each from more seats and cheaper than the one before, \
        and no Family Sharing. Read get_subscriptions with waysToPay: true first, for what's on, and get_price_points \
        for Apple's prices. Both need the app's own code: say so in details when the project doesn't have it yet. Give a \
        title (at most 8 words, e.g. “Offer it in 173 countries”) and why with one number about what people do today; \
        never promise money. You can't add, change or stop anything yourself. withdraw: true takes your suggestion back.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "productId": MCPToolDefinition.string("The subscription's Apple ID, product ID or name."),
                "way": MCPToolDefinition.string("monthly or groups."),
                "territory": MCPToolDefinition.string("The country the prices are in, e.g. DEU. Left out, a big App Store it's sold in."),
                "monthlyPrice": ["type": "number", "description": "monthly: the price of each month, e.g. 3.99."],
                "territories": [
                    "type": "array", "items": ["type": "string"],
                    "description": "monthly: only in these countries (codes). Left out, everywhere Apple allows.",
                ],
                "steps": [
                    "type": "array",
                    "description": "groups: up to 4, fewest seats first, e.g. [{fromSeats: 2, price: 35.99}, {fromSeats: 10, price: 31.99}].",
                    "items": [
                        "type": "object",
                        "properties": [
                            "fromSeats": ["type": "integer", "description": "The price is for each seat from this many."],
                            "price": ["type": "number", "description": "Each seat's price for the subscription's own period."],
                        ],
                        "required": ["fromSeats", "price"],
                    ],
                ],
                "title": MCPToolDefinition.string("What to do, at most 8 words, e.g. “Offer it in 173 countries”."),
                "why": MCPToolDefinition.why("Why, for the person. Never what it would earn."),
                "withdraw": ["type": "boolean", "description": "true: take back your suggestion for this subscription (and way, when sent)."],
            ]),
            required: ["appId", "productId"]
        ),
        proposalKind: .prices
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let catalog = try await MCPPriceCatalog.load(app: arguments.string("appId"), in: context.workspace)
        let product = try catalog.requireProduct(arguments.string("productId"))
        let target = String(localized: "\(catalog.app.name) · \(product.name) · Ways to Pay", comment: "kind:other")
        guard context.allows(.prices) else { return .refused(MCPProposalKind.prices.refusal, target: target) }
        let way = try Self.way(arguments.optionalString("way"))
        if try arguments.optionalBool("withdraw") == true {
            return withdraw(way, of: product, appID: catalog.app.id, client: context.clientName, target: target)
        }
        guard !product.isInAppPurchase else {
            return .refused(
                String(localized: "Ways to Pay is for subscriptions; \(product.name) is an in-app purchase.", comment: "kind:error"), target: target
            )
        }
        guard let way else { throw MCPToolError.invalidArgument(name: "way", expected: "monthly or groups") }
        let title = try arguments.string("title")
        let why = try arguments.string("why")
        let layers = try arguments.layers()
        if let refusal = WaysToPayProposalCheck.textRefusal(title: title, why: why, details: layers?.details)
            ?? waitingRefusal(way, product: product, catalog: catalog)
        {
            return .refused(refusal, target: target)
        }
        let ways: WaysToPay
        do {
            ways = try await reader(context.workspace.services.push).ways(for: product)
        } catch {
            let what = String(localized: "\(product.name)’s ways to pay didn’t load.", comment: "kind:error")
            throw MCPToolError.unavailable(AppleErrorCopy(what, error: error).text)
        }
        var suggestion = WaysToPaySuggestion(
            id: "wtp-\(UUID().uuidString.prefix(8).lowercased())", productID: product.id, way: way, territoryID: "",
            title: title, why: why, layers: layers, source: context.clientName, receivedAt: now()
        )
        let refusal = switch way {
        case .monthly: try await fillMonthly(&suggestion, arguments: arguments, ways: ways, product: product, catalog: catalog)
        case .groups: try await fillGroups(&suggestion, arguments: arguments, ways: ways, product: product, catalog: catalog)
        }
        if let refusal { return .refused(refusal, target: target) }
        store().add(suggestion, for: catalog.app.id)
        return suggested(suggestion, product: product, target: target)
    }

    // MARK: - Reading the arguments

    private static func way(_ text: String?) throws -> WayToPay? {
        guard let text else { return nil }
        guard let way = WayToPay(rawValue: text.lowercased()) else {
            throw MCPToolError.invalidArgument(name: "way", expected: "monthly or groups")
        }
        return way
    }

    /// The country the prices are in: the one asked for, else the one the
    /// card opens with. Nil when it isn't one of `allowed`.
    private func territory(_ arguments: MCPToolArguments, allowed: Set<String>, or start: String) throws -> String? {
        guard let text = try arguments.optionalString("territory") else { return allowed.contains(start) ? start : nil }
        return TerritoryCatalog.standard.territory(code: text.uppercased()).map(\.id).flatMap { allowed.contains($0) ? $0 : nil }
    }

    /// Reads and checks paying monthly into `suggestion`; the refusal, or
    /// nil when it stands.
    private func fillMonthly(
        _ suggestion: inout WaysToPaySuggestion, arguments: MCPToolArguments, ways: WaysToPay, product: PricingProduct, catalog: MCPPriceCatalog
    ) async throws -> String? {
        let yearly = catalog.catalog.siblings(of: product).first { $0.period == .oneYear }
        if let refusal = WaysToPayProposalCheck.monthlyRefusal(ways, product: product, yearly: yearly) { return refusal }
        let plan = ways.monthly.value ?? MonthlyPlan()
        if let codes = try arguments.optionalStrings("territories") {
            let ids = codes.map { TerritoryCatalog.standard.territory(code: $0.uppercased())?.id ?? $0 }
            if let refusal = WaysToPayProposalCheck.countriesRefusal(ids, ways: ways) { return refusal }
            suggestion.territoryIDs = Set(ids) == ways.monthlyTerritoryIDs ? nil : Set(ids).sorted()
        }
        let allowed = suggestion.territoryIDs.map(Set.init) ?? ways.monthlyTerritoryIDs
        let start = WaysToPayText.ordered(allowed).first ?? ""
        guard let id = try territory(arguments, allowed: allowed, or: start), let yearlyPrice = ways.prices[id] else {
            return String(
                localized: "territory has to be a country it’s offered in, not the United States or Singapore. Try \(start).", comment: "kind:error"
            )
        }
        guard let price = arguments.values["monthlyPrice"].flatMap({ MCPPriceValue.decimal(from: $0) }) else {
            throw MCPToolError.invalidArgument(name: "monthlyPrice", expected: "the price of each month")
        }
        let ladder = try? await reader(catalog.workspace.services.push).monthlyPoints(for: product, yearly: [id: yearlyPrice.pricePointID])[id]
        let points = ladder.map { MonthlyPlanRule.points(in: $0, yearly: yearlyPrice.price) } ?? []
        let currency = WaysToPayText.currency(id)
        if let refusal = WaysToPayProposalCheck.monthlyPriceRefusal(price, yearly: yearlyPrice.price, points: points, currency: currency) {
            return refusal
        }
        guard !plan.isOffered || plan.prices[id]?.price != price || plan.territoryIDs != allowed else {
            return String(localized: "It’s \(currency.format(price)) a month there already. Nothing to change.", comment: "kind:error")
        }
        suggestion.territoryID = id
        suggestion.monthlyPrice = price
        return nil
    }

    /// The same for groups.
    private func fillGroups(
        _ suggestion: inout WaysToPaySuggestion, arguments: MCPToolArguments, ways: WaysToPay, product: PricingProduct, catalog: MCPPriceCatalog
    ) async throws -> String? {
        if let refusal = WaysToPayProposalCheck.groupsRefusal(ways, product: product) { return refusal }
        let start = GroupPricesEditor.firstTerritory(in: ways)
        guard let id = try territory(arguments, allowed: Set(ways.prices.keys), or: start), let first = ways.prices[id] else {
            return String(localized: "territory has to be a country it’s sold in. Try \(start).", comment: "kind:error")
        }
        let steps = try (arguments.optionalArray("steps") ?? []).enumerated().map { index, step in
            guard let seats = step["fromSeats"]?.intValue, let price = step["price"].flatMap({ MCPPriceValue.decimal(from: $0) }) else {
                throw MCPToolError.invalidArgument(name: "steps[\(index)]", expected: "{fromSeats: a whole number, price: a number}")
            }
            return WaysToPaySuggestion.Step(fromSeats: seats, price: price)
        }
        let ladders = try? await catalog.workspace.services.pricing.ladders(
            for: product, territoryIDs: [id], commission: catalog.workspace.commission()
        )
        if let refusal = WaysToPayProposalCheck.stepsRefusal(
            steps, first: first.price, points: ladders?[id]?.points ?? [], currency: WaysToPayText.currency(id),
            sellsToOrganizations: ways.sellsToOrganizations
        ) { return refusal }
        guard first.steps.map({ WaysToPaySuggestion.Step(fromSeats: $0.fromSeats, price: $0.price) }) != steps else {
            return String(localized: "Groups pay these prices already. Nothing to change.", comment: "kind:error")
        }
        suggestion.territoryID = id
        suggestion.steps = steps
        return nil
    }

    // MARK: - Answers

    /// The same card, or the subscription's prices, wait in Review & Push.
    private func waitingRefusal(_ way: WayToPay, product: PricingProduct, catalog: MCPPriceCatalog) -> String? {
        let queue = catalog.workspace.changes
        if let change = queue.change(id: way.changeID(subscriptionID: product.id)) {
            return String(localized: "“\(change.newValue)” waits in Review & Push. Propose again after the person pushes or undoes it.", comment: "kind:error")
        }
        return nil
    }

    private func withdraw(_ way: WayToPay?, of product: PricingProduct, appID: StoreApp.ID, client: String, target: String) -> MCPToolOutcome {
        let count = store().remove(from: appID) { suggestion in
            suggestion.productID == product.id && suggestion.source == client && (way == nil || suggestion.way == way)
        }
        guard count > 0 else {
            return .refused(String(localized: "No suggestion of yours waits for \(product.name).", comment: "kind:error"), target: target)
        }
        return MCPToolOutcome(result: ["status": "withdrawn"], isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }

    private func suggested(_ suggestion: WaysToPaySuggestion, product: PricingProduct, target: String) -> MCPToolOutcome {
        MCPToolOutcome(
            result: [
                "status": "suggested",
                "suggestionId": .string(suggestion.id),
                "shows": .string(suggestion.valueText),
                "showsIn": .string("""
                \(product.name) → Ways to Pay, inside “\(suggestion.way.title)”. The person accepts, changes or dismisses it; \
                nothing is queued or pushed.
                """),
            ],
            isError: false,
            logLines: [.init(target: target, outcome: .proposed)]
        )
    }
}
