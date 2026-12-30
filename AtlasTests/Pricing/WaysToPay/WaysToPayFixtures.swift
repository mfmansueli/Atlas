//
//  WaysToPayFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// A 1-year subscription sold in five countries, two of them without
/// monthly payments, and what App Store Connect has for it.
enum WaysToPayFixtures {
    static let appID = "app"
    static let yearly = product(id: "year", name: "Plus Annual", period: .oneYear)
    static let monthlyProduct = product(id: "month", name: "Plus Monthly", period: .oneMonth)
    static let yearlyPrices = ["USA": "39.99", "DEU": "39.99", "GBR": "34.99", "JPN": "5800", "SGP": "54.98"]
    static let monthlyPrices = ["DEU": "3.99", "GBR": "3.49", "JPN": "580"]

    static func product(id: String, name: String, period: SubscriptionPeriod) -> PricingProduct {
        PricingProduct(
            id: id, name: name, productID: "plus.\(id)", period: period, isInAppPurchase: false, inAppPurchaseType: nil, reviewState: "Approved",
            stateCode: "APPROVED"
        )
    }

    static func money(_ text: String) -> Decimal { PricingFixtures.money(text) }

    // MARK: - Prices

    static func price(_ id: String, _ amount: String, steps: [GroupPriceStep] = [], startDay: String? = nil, prefix: String = "now") -> WaysToPayPrice {
        WaysToPayPrice(id: "\(prefix)-\(id)", price: money(amount), pricePointID: "\(id)-\(amount)", startDay: startDay, steps: steps)
    }

    static func month(_ id: String, _ amount: String, startDay: String? = nil, prefix: String = "month") -> WaysToPayPrice {
        WaysToPayPrice(id: "\(prefix)-\(id)", price: money(amount), pricePointID: "m-\(id)-\(amount)", startDay: startDay)
    }

    static func monthPoint(_ id: String, _ amount: String) -> WaysToPayPoint {
        WaysToPayPoint(price: money(amount), pricePointID: "m-\(id)-\(amount)")
    }

    static func steps(_ id: String, _ prices: [(seats: Int, amount: String)]) -> [GroupPriceStep] {
        prices.map { GroupPriceStep(fromSeats: $0.seats, price: money($0.amount), pricePointID: "\(id)-\($0.amount)") }
    }

    /// $35.99 from 2 seats and $31.99 from 10.
    static let american = steps("USA", [(2, "35.99"), (10, "31.99")])

    // MARK: - What's on

    static func ways(
        steps: [String: [GroupPriceStep]] = [:], scheduled: [String: WaysToPayPrice] = [:], monthly: MonthlyPlan = MonthlyPlan(),
        sellsSeats: Bool = true, isFamilySharable: Bool = false, isYearly: Bool = true
    ) -> WaysToPay {
        WaysToPay(
            subscriptionID: yearly.id, isYearly: isYearly, isOnAppStore: true, isFamilySharable: isFamilySharable, sellsSeats: sellsSeats,
            sellsToOrganizations: false, territoryIDs: Set(yearlyPrices.keys),
            prices: yearlyPrices.reduce(into: [:]) { $0[$1.key] = price($1.key, $1.value, steps: steps[$1.key] ?? []) },
            scheduled: scheduled, monthly: .read(monthly)
        )
    }

    /// On the App Store in the three countries Apple allows.
    static var plan: MonthlyPlan {
        MonthlyPlan(
            availabilityID: "av2", territoryIDs: Set(monthlyPrices.keys), prices: monthlyPrices.reduce(into: [:]) { $0[$1.key] = month($1.key, $1.value) }
        )
    }

    /// Every country's steps, each a tenth and a fifth cheaper.
    static var everySteps: [String: [GroupPriceStep]] {
        [
            "USA": american,
            "DEU": steps("DEU", [(2, "35.99"), (10, "31.99")]),
            "GBR": steps("GBR", [(2, "30.99"), (10, "27.99")]),
            "JPN": steps("JPN", [(2, "5200"), (10, "4600")]),
            "SGP": steps("SGP", [(2, "48.99"), (10, "43.99")]),
        ]
    }

    // MARK: - Apple's points

    /// Prices for a year: every whole amount less a cent, or hundreds of yen.
    static func ladder(_ id: String) -> PricePointLadder {
        let prices = id == "JPN" ? (1...70).map { String($0 * 100) } : (1...70).map { "\($0 - 1).99" }
        return ladder(id, prices: prices + [yearlyPrices[id]].compactMap(\.self), prefix: "")
    }

    /// Prices for a month, some outside Apple's range.
    static func monthlyLadder(_ id: String) -> PricePointLadder {
        let prices = id == "JPN"
            ? ["400", "450", "500", "550", "580", "600", "700", "750", "800"]
            : ["2.49", "2.99", "3.49", "3.99", "4.49", "4.99", "5.49"]
        return ladder(id, prices: prices, prefix: "m-")
    }

    private static func ladder(_ id: String, prices: [String], prefix: String) -> PricePointLadder {
        PricePointLadder(territoryID: id, currencyCode: WaysToPayText.currency(id).code, points: prices.map { amount in
            PricePoint(customerPrice: money(amount), proceeds: money(amount), appStoreConnectID: "\(prefix)\(id)-\(amount)")
        })
    }

    // MARK: - Changes

    static func factory(_ ways: WaysToPay) -> WaysToPayChangeFactory {
        WaysToPayChangeFactory(appID: appID, product: yearly, ways: ways)
    }

    /// Paying monthly everywhere Apple allows, €3.99 in Germany.
    static var monthlyDraft: MonthlyPlanDraft {
        MonthlyPlanDraft(territoryID: "DEU", prices: monthlyPrices.reduce(into: [:]) { $0[$1.key] = monthPoint($1.key, $1.value) })
    }

    static func creates(_ change: PendingChange) -> [SubscriptionPriceCreateRequest] {
        change.requests.compactMap(SubscriptionPriceCreateRequest.init)
    }
}
