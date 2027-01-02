//
//  SubscriptionPricesFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// `GET /v1/subscriptions/{id}/prices` as App Store Connect answers it,
/// price by price.
enum SubscriptionPricesFixtures {
    static let today = "2026-12-29"
    static let commission = Commission.smallBusiness

    /// One price of the answer; its point's ID is `price-<amount>`.
    static func price(
        _ id: String, _ territoryID: String, _ amount: String, start: String? = nil, preserved: Bool = false,
        plan: String? = "UPFRONT", tiers: Bool = false
    ) -> String {
        let day = start.map { "\"\($0)\"" } ?? "null"
        let planType = plan.map { ",\"planType\":\"\($0)\"" } ?? ""
        let steps = tiers ? #","additionalPriceTiers":{"data":[{"type":"subscriptionPriceTiers","id":"tier-\#(id)"}]}"# : ""
        return """
        {"type":"subscriptionPrices","id":"\(id)","attributes":{"startDate":\(day),"preserved":\(preserved)\(planType)},
         "relationships":{"territory":{"data":{"type":"territories","id":"\(territoryID)"}},
         "subscriptionPricePoint":{"data":{"type":"subscriptionPricePoints","id":"price-\(amount)"}}\(steps)}}
        """
    }

    static func answer(_ prices: [String], amounts: [String]) -> Data {
        let points = amounts.map {
            #"{"type":"subscriptionPricePoints","id":"price-\#($0)","attributes":{"customerPrice":"\#($0)","proceeds":"\#($0)"}}"#
        }
        return Data(#"{"data":[\#(prices.joined(separator: ","))],"included":[\#(points.joined(separator: ","))]}"#.utf8)
    }

    static func document(_ prices: [String], amounts: [String]) throws -> LivePricingMapper.SubscriptionPrices {
        try JSONDecoder().decode(LivePricingMapper.SubscriptionPrices.self, from: answer(prices, amounts: amounts))
    }

    /// Japan: ¥600 today, ¥500 kept for earlier subscribers, ¥400 ended,
    /// ¥800 from January 5, and a monthly payment of ¥60. Brazil: 19.90 with
    /// prices for groups.
    static func sample() throws -> LivePricingMapper.SubscriptionPrices {
        try document([
            price("kept", "JPN", "500", start: "2026-06-01", preserved: true),
            price("later", "JPN", "800", start: "2027-01-05"),
            price("now", "JPN", "600", start: "2026-06-01"),
            price("ended", "JPN", "400"),
            price("monthly", "JPN", "60", start: "2026-06-01", plan: "MONTHLY"),
            price("groups", "BRA", "19.90", tiers: true),
        ], amounts: ["400", "500", "600", "800", "60", "19.90"])
    }

    /// ¥800 from January 5, as App Store Connect has it.
    static func scheduledResource(
        subscriptionID: String = "monthly", territoryID: String = "JPN", amount: String = "800"
    ) -> ScheduledSubscriptionPrice {
        ScheduledSubscriptionPrice(
            id: "later", subscriptionID: subscriptionID, territoryID: territoryID, pricePointID: "price-\(amount)", startDay: "2027-01-05"
        )
    }

    /// ¥800 from January 5, as Pricing keeps it.
    static func scheduled(subscriptionID: String = "monthly", territoryID: String = "JPN", amount: String = "800") -> ScheduledPrice {
        ScheduledPrice(
            resource: scheduledResource(subscriptionID: subscriptionID, territoryID: territoryID, amount: amount),
            point: PricePoint(
                customerPrice: PricingFixtures.money(amount), proceeds: PricingFixtures.money(amount), appStoreConnectID: "price-\(amount)"
            )
        )
    }
}
