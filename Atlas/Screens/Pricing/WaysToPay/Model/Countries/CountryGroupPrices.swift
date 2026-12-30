//
//  CountryGroupPrices.swift
//  Atlas
//

import Foundation

/// A country's prices for groups, as a new price in Prices by Country needs
/// them: Apple takes a price and its steps as one, so today's steps go with
/// the new price or are lost.
struct CountryGroupPrices: Hashable, Sendable {
    /// Today's steps, fewest seats first; nil when they couldn't be read.
    var steps: [GroupPriceStep]?
    /// Other group prices start there on this day ("2027-01-15").
    var nextDay: String?

    /// The highest price a group pays for an extra seat.
    var firstStep: GroupPriceStep? { steps?.first }

    /// Why `price` for one seat can't take the steps along, in one
    /// sentence; nil when it can.
    func stop(at price: Decimal, place: String, currency: CurrencyFormat) -> String? {
        if let nextDay {
            return String(
                localized: "\(place)’s group prices change on \(WaysToPayText.day(nextDay)). Change both in Ways to Pay.", comment: "kind:error"
            )
        }
        guard let steps else { return SubscriptionPriceStop.groupPricesText(place) }
        guard let first = steps.first, price <= first.price else { return nil }
        return String(
            localized: "Groups in \(place) pay \(currency.format(first.price)) from \(first.fromSeats) seats. Go above it, or change both in Ways to Pay.",
            comment: "kind:error"
        )
    }
}
