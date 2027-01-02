//
//  CountryPriceEdit.swift
//  Atlas
//

import Foundation

/// What a person sets for one country in Prices by Country: Apple's
/// automatic price, one of the territory's price points, or today's price,
/// taking back what's scheduled there.
enum CountryPriceEdit: Hashable, Sendable {
    case automatic
    /// A customer price in the territory's currency; it lands on Apple's
    /// point at exactly that price.
    case price(Decimal)
    /// An in-app purchase's price stays as it is today: what's set there
    /// for a later day goes.
    case today
}
