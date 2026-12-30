//
//  LivePricingMapper+Prices.swift
//  Atlas
//

import Foundation

/// Which of a subscription's prices Pricing shows: today's, the ones that
/// start later and a year paid monthly's (`SubscriptionPriceReading` tells
/// them apart).
extension LivePricingMapper {
    typealias SubscriptionPrices = PricingAPIDocument<SubscriptionPriceAttributes>

    /// Today's price per territory, paid all at once unless
    /// `plan` says the monthly one.
    static func currentPrices(
        _ document: SubscriptionPrices, plan: SubscriptionPlanType = .upfront, commission: Commission, today: String
    ) -> [String: PricePoint] {
        points(of: SubscriptionPriceReading.current(document.data, plan: plan, today: today), in: document, commission: commission)
    }

    /// The start day ("2026-11-02") of each territory's price in effect
    /// today, where Apple gives one: the price history dates a change made
    /// outside Atlas by it. Same choice of price as `currentPrices`.
    static func currentStartDays(_ document: SubscriptionPrices, today: String) -> [String: String] {
        SubscriptionPriceReading.current(document.data, today: today).compactMapValues(\.attributes.startDate)
    }

    /// The price each territory has for a later day.
    static func scheduledPrices(
        _ document: SubscriptionPrices, subscriptionID: String, commission: Commission, today: String
    ) -> [String: ScheduledPrice] {
        let prices = SubscriptionPriceReading.scheduled(document.data, today: today)
        let points = points(of: prices, in: document, commission: commission)
        return points.reduce(into: [:]) { result, entry in
            guard let price = prices[entry.key], let day = price.attributes.startDate, let pointID = entry.value.appStoreConnectID else { return }
            let resource = ScheduledSubscriptionPrice(
                id: price.id, subscriptionID: subscriptionID, territoryID: entry.key, pricePointID: pointID, startDay: day
            )
            result[entry.key] = ScheduledPrice(resource: resource, point: entry.value)
        }
    }

    private static func points(
        of prices: [String: SubscriptionPriceReading.Price], in document: SubscriptionPrices, commission: Commission
    ) -> [String: PricePoint] {
        let included = document.includedByKey()
        return prices.compactMapValues { price in
            guard let point = price.related("subscriptionPricePoint") else { return nil }
            let attributes = included[point]?.attributes
            return pricePoint(
                id: point.id,
                attributes: SubscriptionPricePointAttributes(
                    customerPrice: attributes?.customerPrice, proceeds: attributes?.proceeds, proceedsYear2: attributes?.proceedsYear2
                ),
                commission: commission
            )
        }
    }
}
