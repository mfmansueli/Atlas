//
//  PurchaseScheduleDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Lumen Lifetime's prices on a later day, as DEBUG scenes: an in-app
/// purchase's price schedule in Prices by Country.
///
/// - `pr-prod-life-later`: Japan has a price for 30 days from today, with
///   Cancel.
/// - `pr-prod-life-date`: Brazil's new price waits for that day, which the
///   footer shows.
/// - `pr-prod-life-start`: Schedule Price Changes open on its page.
enum PurchaseScheduleDebugScenes {
    static let ids = ["pr-prod-life-later", "pr-prod-life-date", "pr-prod-life-start"]

    private static let lifetime = SamplePricingCatalog.lumenLifetimeID

    private static var laterDay: String { AnalyticsDay(.now).adding(30).iso }

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "pr-prod-life-later":
            AnyView(PricesByCountryDebugHost(
                productID: lifetime, focusedTerritory: "JPN", services: SamplePricingServices(hasLaterPrices: true)
            ))
        case "pr-prod-life-date":
            AnyView(PricesByCountryDebugHost(productID: lifetime, focusedTerritory: "BRA") { model in
                guard let row = model.countryRow(productID: lifetime, territoryID: "BRA"),
                      let price = CountryPriceChoice.step(
                          row.current.customerPrice, by: -1, in: model.countryPricePoints(productID: lifetime, territoryID: "BRA")
                      )
                else { return }
                await model.setCountryPrice(.price(price), productID: lifetime, territoryID: "BRA")
                model.setSchedule(PriceSchedule(startDay: laterDay), productID: lifetime)
            })
        case "pr-prod-life-start":
            PricingDebugScenes.scene(launch: PricingDebugLaunch(
                productID: lifetime, productTab: .pricesByCountry, schedule: PriceSchedule(startDay: laterDay), showsSchedule: true
            ))
        default:
            nil
        }
    }
}
#endif
