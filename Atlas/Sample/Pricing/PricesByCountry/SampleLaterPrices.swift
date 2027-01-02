//
//  SampleLaterPrices.swift
//  Atlas
//

import Foundation

/// What App Store Connect can hold beside today's prices, added to a sample
/// sheet (`pr-prod-later`): Japan's price from January 5, a year paid
/// monthly in Brazil and group prices in Germany; for an in-app purchase,
/// Japan's price 30 days from today (`pr-prod-life-later`).
enum SampleLaterPrices {
    static let territoryIDs = ["BRA", "DEU", "JPN"]

    static func addingToPurchase(_ sheet: ProductPriceSheet, today: Date = .now) -> ProductPriceSheet {
        let current = (sheet.manualTerritoryIDs ?? [sheet.baseTerritoryID]).compactMap { territoryID in
            sheet.prices[territoryID]?.current.appStoreConnectID.map { ManualPrice(territoryID: territoryID, pricePointID: $0) }
        }
        let day = AnalyticsDay(today)
        var schedule = ManualPriceSchedule(baseTerritoryID: sheet.baseTerritoryID, prices: current, today: day.iso)
        if let japan = sheet.prices["JPN"], let later = sheet.ladders["JPN"]?.points.first(where: { $0.customerPrice > japan.current.customerPrice }),
           let id = later.appStoreConnectID
        {
            schedule.set(id, in: "JPN", from: day.adding(30).iso)
        }
        return sheet.with(schedule)
    }

    static func adding(to sheet: ProductPriceSheet) -> ProductPriceSheet {
        var sheet = sheet
        if let japan = sheet.prices["JPN"], let later = sheet.ladders["JPN"]?.points.first(where: { $0.customerPrice > japan.current.customerPrice }) {
            let resource = ScheduledSubscriptionPrice(
                id: "debug-later-JPN", subscriptionID: sheet.productID, territoryID: "JPN",
                pricePointID: later.appStoreConnectID ?? "", startDay: "2027-01-05"
            )
            sheet.scheduled["JPN"] = ScheduledPrice(resource: resource, point: later)
        }
        if let brazil = sheet.prices["BRA"], let monthly = sheet.ladders["BRA"]?.nearest(to: brazil.current.customerPrice / 10) {
            sheet.monthlyPlan["BRA"] = monthly
        }
        if let germany = sheet.prices["DEU"], let less = sheet.ladders["DEU"]?.nearest(to: germany.current.customerPrice * 9 / 10) {
            let step = GroupPriceStep(fromSeats: 2, price: less.customerPrice, pricePointID: less.appStoreConnectID ?? "")
            sheet.groupPrices["DEU"] = CountryGroupPrices(steps: [step])
        }
        return sheet
    }
}
