//
//  AppPriceAvailabilityMapper.swift
//  Atlas
//

import Foundation

/// Turns App Store Connect's price schedule, price points, availability
/// and territories into Pricing's models.
enum AppPriceAvailabilityMapper {
    /// The schedule's price today, every price set by hand and what starts
    /// later. Prices in effect have started (no start date, or today or
    /// before) and haven't ended; the latest start wins. Apple's proceeds
    /// are taken as they are, as for in-app purchases.
    static func currentPrice(
        scheduleID: String,
        baseTerritoryID: String,
        prices: PricingAPIDocument<AppPriceAttributes>,
        today: String
    ) -> AppCurrentPrice {
        let included = prices.includedByKey()
        let currency = { (territoryID: String) in
            included[PricingAPIIdentifier(type: "territories", id: territoryID)]?.attributes?.currency ?? AppTerritory(id: territoryID).currencyCode
        }
        let point = { (id: String) -> PricePoint? in
            let attributes = included[PricingAPIIdentifier(type: "appPricePoints", id: id)]?.attributes
            guard let customerPrice = LivePricingMapper.decimal(attributes?.customerPrice) else { return nil }
            return PricePoint(customerPrice: customerPrice, proceeds: LivePricingMapper.decimal(attributes?.proceeds) ?? 0, appStoreConnectID: id)
        }
        let manual = prices.data.compactMap { price -> ManualPrice? in
            guard let territoryID = price.related("territory")?.id, let pointID = price.related("appPricePoint")?.id else { return nil }
            return ManualPrice(
                territoryID: territoryID, pricePointID: pointID, startDay: price.attributes.startDate, endDay: price.attributes.endDate
            )
        }
        let schedule = ManualPriceSchedule(baseTerritoryID: baseTerritoryID, prices: manual, today: today)
        let scheduled = schedule.prices.compactMap { price -> AppScheduledPrice? in
            guard let startDay = price.startDay, let point = point(price.pricePointID) else { return nil }
            return AppScheduledPrice(territoryID: price.territoryID, currencyCode: currency(price.territoryID), point: point, startDay: startDay)
        }
        return AppCurrentPrice(
            scheduleID: scheduleID,
            baseTerritoryID: baseTerritoryID,
            currencyCode: currency(baseTerritoryID),
            point: schedule.current(in: baseTerritoryID).flatMap { point($0.pricePointID) },
            manualPrices: schedule.prices,
            scheduled: scheduled.sorted { ($0.startDay, $0.territoryID) < ($1.startDay, $1.territoryID) }
        )
    }

    /// One territory's points, lowest first, with Apple's IDs.
    static func ladder(_ document: PricingAPIDocument<SubscriptionPricePointAttributes>, territoryID: String) -> PricePointLadder {
        let currency = document.included?.first { $0.type == "territories" && $0.id == territoryID }?.attributes?.currency
        let points = document.data.compactMap { resource -> PricePoint? in
            guard resource.related("territory").map({ $0.id == territoryID }) ?? true,
                  let price = LivePricingMapper.decimal(resource.attributes.customerPrice)
            else { return nil }
            return PricePoint(customerPrice: price, proceeds: LivePricingMapper.decimal(resource.attributes.proceeds) ?? 0, appStoreConnectID: resource.id)
        }
        return PricePointLadder(territoryID: territoryID, currencyCode: currency ?? AppTerritory(id: territoryID).currencyCode, points: points)
    }

    /// The availability and its countries and regions.
    static func availability(
        id: String,
        availableInNewTerritories: Bool?,
        territories: [AppInformationResourceDocument<TerritoryAvailabilityAttributes>.Resource]
    ) -> AppAvailability {
        AppAvailability(
            id: id,
            availableInNewTerritories: availableInNewTerritories,
            territories: territories.compactMap { resource in
                guard let territoryID = resource.relationshipID("territory") else { return nil }
                return AppTerritoryAvailability(
                    id: resource.id,
                    territoryID: territoryID,
                    isAvailable: resource.attributes.available ?? false,
                    releaseDate: resource.attributes.releaseDate,
                    isPreOrder: resource.attributes.preOrderEnabled ?? false,
                    contentStatuses: resource.attributes.contentStatuses ?? []
                )
            }
        )
    }

    static func territories(_ resources: [AppStoreConnectResource<TerritoryAttributes>]) -> [AppTerritory] {
        AppTerritory.sorted(resources.map { AppTerritory(id: $0.id, currencyCode: $0.attributes.currency) })
    }
}
