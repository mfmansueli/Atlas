//
//  AppCurrentPrice.swift
//  Atlas
//

import Foundation

/// The app's own price as its schedule has it: today's price in the base
/// territory (Apple equalizes every other one from it), every price set by
/// hand, and what's scheduled for a later day.
struct AppCurrentPrice: Hashable, Sendable {
    var scheduleID: String
    /// e.g. "USA".
    var baseTerritoryID: String
    var currencyCode: String
    /// Today's price in the base territory; nil when the schedule has none
    /// there today.
    var point: PricePoint?
    /// Every price set by hand from today on, in every country: a new
    /// schedule sends them all again, so none is lost.
    var manualPrices: [ManualPrice] = []
    /// Prices that start on a later day, the soonest first.
    var scheduled: [AppScheduledPrice] = []

    var isFree: Bool { point.map { $0.customerPrice == 0 } ?? false }

    /// "Free", "$2.99"; "No price" without one today.
    var formattedPrice: String {
        guard let point else { return String(localized: "No price") }
        return AppPriceText.price(point.customerPrice, currencyCode: currencyCode)
    }

    var baseTerritory: AppTerritory { AppTerritory(id: baseTerritoryID, currencyCode: currencyCode) }

    /// Other countries or regions whose price is set by hand today. They
    /// keep it when the base price changes.
    var otherManualTerritoryIDs: [String] {
        Set(manualPrices.filter { $0.startDay == nil && $0.territoryID != baseTerritoryID }.map(\.territoryID)).sorted()
    }

    /// Countries or regions with a price for a later day, the base first.
    var scheduledTerritoryIDs: [String] {
        let others = Set(scheduled.map(\.territoryID)).subtracting([baseTerritoryID]).sorted()
        return scheduled.contains { $0.territoryID == baseTerritoryID } ? [baseTerritoryID] + others : others
    }

    /// "$0.99 from Jan 5, $2.99 from Jan 12"; nil with nothing scheduled.
    func scheduledText(in territoryID: String) -> String? {
        let texts = scheduled.filter { $0.territoryID == territoryID }.map(\.text)
        return texts.isEmpty ? nil : texts.joined(separator: ", ")
    }

    /// The prices set by hand, as a schedule. Without them read, today's
    /// base price is all there is.
    func schedule(today: String) -> ManualPriceSchedule {
        var prices = manualPrices
        if prices.isEmpty, let id = point?.appStoreConnectID {
            prices = [ManualPrice(territoryID: baseTerritoryID, pricePointID: id)]
        }
        return ManualPriceSchedule(baseTerritoryID: baseTerritoryID, prices: prices, today: today)
    }
}
