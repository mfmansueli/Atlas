//
//  DebugWaysToPay.swift
//  Atlas
//

#if DEBUG
import Foundation

/// How people can pay for Lumen's subscriptions in the `wp-*` scenes, over
/// the same sample prices and point IDs as Prices by Country.
@MainActor
enum DebugWaysToPay {
    /// The prices board 112 shows.
    private static let annualPrices: [String: Decimal] = [
        "USA": decimal("39.99"), "DEU": decimal("39.99"), "GBR": decimal("34.99"), "BRA": decimal("129.90"), "JPN": 5800,
    ]
    private static let monthlyPayments: [String: Decimal] = [
        "DEU": decimal("3.99"), "GBR": decimal("3.49"), "BRA": decimal("12.90"), "JPN": 580,
    ]
    nonisolated static let newPricesDay = "2027-01-15"

    static func ways(for product: PricingProduct, state: WaysToPayDebugState) -> WaysToPay {
        let sheet = SamplePriceSheets.sheet(for: product, commission: .smallBusiness, canReadSales: true)
        let isYearly = product.period == .oneYear
        let isLive = state == .live || state == .scheduled
        var prices: [String: WaysToPayPrice] = [:]
        for (id, price) in sheet.prices {
            let amount = isYearly ? annualPrices[id] ?? price.current.customerPrice : price.current.customerPrice
            prices[id] = WaysToPayPrice(id: "debug-price-\(id)", price: amount, pricePointID: pointID(amount, in: id, of: product), startDay: "2026-03-01")
            if isLive { prices[id]?.steps = steps(shares: [90, 80, 70], of: amount, in: id, product: product) }
        }
        var ways = WaysToPay(
            subscriptionID: product.id, isYearly: isYearly, isOnAppStore: true, isFamilySharable: state == .familySharing,
            sellsSeats: state != .familySharing, sellsToOrganizations: false, territoryIDs: Set(prices.keys), prices: prices, scheduled: [:],
            monthly: .read(MonthlyPlan())
        )
        if state == .scheduled {
            ways.scheduled = prices.reduce(into: [:]) { result, entry in
                var next = entry.value
                next.id = "debug-next-\(entry.key)"
                next.startDay = newPricesDay
                next.steps = steps(shares: [875, 750, 625], per: 1000, of: next.price, in: entry.key, product: product)
                result[entry.key] = next
            }
        }
        if isLive, isYearly {
            ways.monthly = .read(MonthlyPlan(availabilityID: "debug-plan", territoryIDs: ways.monthlyTerritoryIDs, prices: monthly(ways, product: product)))
        }
        if state == .unread {
            let error = AppStoreConnectError.server(statusCode: 500, code: "UNEXPECTED_ERROR", detail: "An unexpected error occurred on the server side.")
            ways.monthly = .unread(AppleErrorCopy(String(localized: "Monthly payments didn’t load.", comment: "kind:error"), error: error))
            ways.groupsFailure = AppleErrorCopy(String(localized: "Group prices didn’t load.", comment: "kind:error"), error: error)
        }
        return ways
    }

    /// A tenth of each yearly price, or the board's.
    private static func monthly(_ ways: WaysToPay, product _: PricingProduct) -> [String: WaysToPayPrice] {
        ways.monthlyTerritoryIDs.reduce(into: [:]) { result, id in
            guard let yearly = ways.prices[id]?.price else { return }
            let amount = month(yearly, in: id)
            result[id] = WaysToPayPrice(id: "debug-month-\(id)", price: amount, pricePointID: monthlyPointID(amount, in: id), startDay: "2026-03-01")
        }
    }

    /// What a month costs where a year costs `yearly`.
    static func month(_ yearly: Decimal, in id: String, share: Decimal = Decimal(1) / 10) -> Decimal {
        if share == Decimal(1) / 10, let known = monthlyPayments[id] { return known }
        let places = WaysToPayText.currency(id).decimals
        return (yearly * share).rounded(scale: places)
    }

    /// Apple's points for a month: every price inside its rule.
    static func monthlyLadder(yearly: Decimal, in id: String) -> PricePointLadder {
        let currency = WaysToPayText.currency(id)
        let unit = currency.decimals == 0 ? Decimal(1) : Decimal(1) / 100
        let lowest = (yearly / 12 / unit).rounded(scale: 0)
        let count = min(max((yearly / 24 / unit).doubleValue, 1), 400)
        let step = max(((yearly / 24 / unit) / Decimal(count)).rounded(scale: 0), 1)
        var prices = (0...Int(count)).map { (lowest + Decimal($0) * step) * unit }
        prices.append(month(yearly, in: id))
        return PricePointLadder(territoryID: id, currencyCode: currency.code, points: Set(prices).sorted().map { price in
            PricePoint(customerPrice: price, proceeds: 0, appStoreConnectID: monthlyPointID(price, in: id))
        })
    }

    static func monthlyPointID(_ price: Decimal, in id: String) -> String {
        "debug-month-\(id)-\(NSDecimalNumber(decimal: price).stringValue)"
    }

    private static func steps(shares: [Int], per whole: Int = 100, of price: Decimal, in id: String, product: PricingProduct) -> [GroupPriceStep] {
        let ladder = SamplePriceSheets.sheet(for: product, commission: .smallBusiness, canReadSales: true).ladders[id]
        return zip([2, 10, 50], shares).compactMap { seats, share in
            let wanted = price * Decimal(share) / Decimal(whole)
            guard let point = ladder?.nearest(to: wanted, rounding: .auto) else { return nil }
            return GroupPriceStep(fromSeats: seats, price: point.customerPrice, pricePointID: point.appStoreConnectID ?? "")
        }
    }

    private static func pointID(_ price: Decimal, in id: String, of product: PricingProduct) -> String {
        "debug-\(product.id)-\(id)-\(NSDecimalNumber(decimal: price).stringValue)"
    }

    nonisolated static func decimal(_ text: String) -> Decimal {
        Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) ?? 0
    }

    // MARK: - The assistant's ideas

    static func suggestion(_ way: WayToPay, productID: String) -> WaysToPaySuggestion {
        switch way {
        case .monthly:
            WaysToPaySuggestion(
                id: "wtp-monthly", productID: productID, way: way, territoryID: "DEU", monthlyPrice: decimal("3.99"),
                title: "Offer it in 173 countries",
                why: "Most people who start on Monthly leave before month 4. A smaller first payment can bring them to the yearly plan.",
                source: "Claude Code", receivedAt: .now
            )
        case .groups:
            WaysToPaySuggestion(
                id: "wtp-groups", productID: productID, way: way, territoryID: "USA",
                steps: [.init(fromSeats: 2, price: decimal("35.99")), .init(fromSeats: 10, price: decimal("31.99"))],
                title: "Lower the price from 2 seats",
                why: "14 of your last 220 reviews ask how to pay for a team or a class.",
                source: "Claude Code", receivedAt: .now
            )
        }
    }
}
#endif
