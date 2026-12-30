//
//  MCPWaysToPayJSON.swift
//  Atlas
//

import Foundation

/// How people can pay each subscription, for `get_subscriptions` with
/// `waysToPay: true`. What couldn't be read is "unknown", never "off".
@MainActor
enum MCPWaysToPayJSON {
    /// Reads every subscription's; one that didn't load is left out.
    static func read(_ products: [PricingProduct], reader: any WaysToPayReading) async -> [PricingProduct.ID: WaysToPay] {
        var ways: [PricingProduct.ID: WaysToPay] = [:]
        _ = try? await ConcurrentReads.map(products) { @MainActor product in
            try? await reader.ways(for: product)
        } arrived: { product, read in
            ways[product.id] = read
        }
        return ways
    }

    static func json(_ ways: WaysToPay?, product: PricingProduct, app: StoreApp, queue: ChangeQueue, suggestions: WaysToPaySuggestionStore) -> JSONValue {
        var json: [String: JSONValue] = ways.map { ["monthly": monthly($0), "groups": groups($0)] }
            ?? ["monthly": ["state": "unknown"], "groups": ["state": "unknown"]]
        let queued = WayToPay.allCases.compactMap { way in
            queue.change(id: way.changeID(subscriptionID: product.id)).map { change -> JSONValue in
                ["way": .string(way.rawValue), "changeId": .string(change.id), "summary": .string(change.newValue), "by": .string(change.source.title)]
            }
        }
        if !queued.isEmpty { json["queued"] = .array(queued) }
        let waiting = suggestions.suggestions(for: app.id).filter { $0.productID == product.id }.map { suggestion -> JSONValue in
            [
                "suggestionId": .string(suggestion.id), "way": .string(suggestion.way.rawValue), "title": .string(suggestion.title),
                "shows": .string(suggestion.valueText), "by": .string(suggestion.source),
            ]
        }
        if !waiting.isEmpty { json["suggestions"] = .array(waiting) }
        return .object(json)
    }

    /// Pay monthly, stay 12 months.
    static func monthly(_ ways: WaysToPay) -> JSONValue {
        guard ways.isYearly else { return ["state": "notPossible", "why": "only a 1-year subscription can be paid monthly for 12 months"] }
        guard case let .read(plan) = ways.monthly else { return ["state": "unknown"] }
        guard plan.isOffered else {
            return ways.monthlyTerritoryIDs.isEmpty
                ? ["state": "notPossible", "why": "Apple doesn't offer it in any country it's sold in"]
                : ["state": "off", "countriesAppleAllows": .int(ways.monthlyTerritoryIDs.count)]
        }
        let id = MonthlyPlanEditor.firstTerritory(in: ways, plan: plan)
        var json: [String: JSONValue] = [
            "state": "on", "countries": .int(plan.territoryIDs.count), "territory": .string(id),
            "monthlyPrice": plan.prices[id].map { MCPPriceValue.json($0.price) } ?? .null,
        ]
        if plan.territoryIDs.count < ways.monthlyTerritoryIDs.count { json["territories"] = .array(plan.territoryIDs.sorted().map { .string($0) }) }
        if let next = plan.nextPrices.sorted(by: { $0.key < $1.key }).first(where: { $0.key == id }) ?? plan.nextPrices.min(by: { $0.key < $1.key }) {
            json["scheduled"] = [
                "startDate": .string(next.value.startDay ?? ""), "territory": .string(next.key), "monthlyPrice": MCPPriceValue.json(next.value.price),
            ]
        }
        return .object(json)
    }

    /// Lower price for groups.
    static func groups(_ ways: WaysToPay) -> JSONValue {
        var json: [String: JSONValue] = ["sellsSeats": .bool(ways.sellsSeats), "familySharing": .bool(ways.isFamilySharable)]
        guard ways.groupsFailure == nil else {
            json["state"] = "unknown"
            return .object(json)
        }
        json["state"] = !ways.hasGroupPrices ? (ways.sellsSeats ? "off" : "notPossible") : "on"
        if !ways.sellsSeats, ways.isFamilySharable { json["why"] = "Family Sharing is on, so Apple doesn't sell several seats" }
        if ways.hasGroupPrices {
            let id = GroupPricesEditor.firstTerritory(in: ways)
            json["territory"] = .string(id)
            json["countries"] = .int(ways.groupTerritoryIDs.count)
            json["firstSeat"] = ways.prices[id].map { MCPPriceValue.json($0.price) } ?? .null
            json["steps"] = steps(ways.prices[id]?.steps ?? [])
            json["note"] = "While it has group prices, App Store Connect's website can't change this subscription's prices; Atlas can."
        }
        let next = GroupPricesEditor.firstTerritory(among: Set(ways.scheduledGroups.keys))
        if let scheduled = ways.scheduledGroups[next] {
            json["scheduled"] = ["startDate": .string(scheduled.startDay ?? ""), "territory": .string(next), "steps": steps(scheduled.steps)]
        }
        return .object(json)
    }

    private static func steps(_ steps: [GroupPriceStep]) -> JSONValue {
        .array(steps.map { ["fromSeats": .int($0.fromSeats), "price": MCPPriceValue.json($0.price)] })
    }
}
