//
//  DebugLaterPrices.swift
//  Atlas
//

#if DEBUG
import Foundation

/// What App Store Connect can hold beside today's prices, added to a sample
/// sheet (`pr-prod-later`): Japan's price from January 5, a year paid
/// monthly in Brazil and group prices in Germany.
enum DebugLaterPrices {
    static let territoryIDs = ["BRA", "DEU", "JPN"]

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
#endif
