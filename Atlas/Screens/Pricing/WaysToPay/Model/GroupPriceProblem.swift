//
//  GroupPriceProblem.swift
//  Atlas
//

import Foundation

/// Why Apple would refuse a set of group prices, and in which field.
struct GroupPriceProblem: Hashable, Sendable {
    enum Field: Hashable, Sendable {
        case seats
        case price
    }

    enum Kind: Hashable, Sendable {
        case tooMany
        case noSeats
        case tooFewSeats
        case tooManySeats
        /// The step before starts at this many.
        case notMoreSeats(Int)
        /// The step from this many seats has none.
        case noPrice(Int)
        /// The seat before costs this.
        case notCheaper(String)
    }

    var stepID: GroupPriceDraftStep.ID?
    /// Nil when it's about the whole set.
    var field: Field?
    var kind: Kind

    /// One sentence that says what to do.
    var text: String {
        switch kind {
        case .tooMany:
            String(localized: "Apple allows five steps, with the first seat. Remove one.", comment: "kind:error")
        case .noSeats:
            String(localized: "Say from how many seats this price starts.", comment: "kind:error")
        case .tooFewSeats:
            String(localized: "The first seat pays the normal price. Start from 2 seats or more.", comment: "kind:error")
        case .tooManySeats:
            String(localized: "One person can buy 100 seats on the App Store. Start from 100 or fewer.", comment: "kind:error")
        case let .notMoreSeats(seats):
            String(localized: "The step before starts at \(seats). Start this one from more seats.", comment: "kind:error")
        case let .noPrice(seats):
            String(localized: "Set a price for each seat from \(seats) seats.", comment: "kind:error")
        case let .notCheaper(price):
            String(localized: "Each step has to cost less than the one before. Set it under \(price).", comment: "kind:error")
        }
    }
}
