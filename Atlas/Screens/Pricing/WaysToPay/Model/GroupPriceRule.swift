//
//  GroupPriceRule.swift
//  Atlas
//

import Foundation

/// Apple's rules for group prices: up to five steps with the first seat,
/// each from more seats and cheaper than the one before.
enum GroupPriceRule {
    /// With the first seat.
    static let mostSteps = 5
    static let fewestSeats = 2
    /// One person's seats on the App Store.
    static let mostSeats = 100
    /// Taking the steps away needs this many days: Apple's prices take time
    /// to reach every country.
    static let daysToRemove = 2

    /// The first thing Apple would refuse in `steps`, with where; nil when
    /// nothing is. `first` is what the first seat pays.
    static func problem(
        in steps: [GroupPriceDraftStep], first: Decimal, currency: CurrencyFormat, sellsToOrganizations: Bool = false
    ) -> GroupPriceProblem? {
        guard steps.count < mostSteps else { return GroupPriceProblem(stepID: steps.last?.id, field: nil, kind: .tooMany) }
        var seats = 1
        var price = first
        for step in steps {
            guard let from = step.fromSeats else { return GroupPriceProblem(stepID: step.id, field: .seats, kind: .noSeats) }
            guard from >= fewestSeats else { return GroupPriceProblem(stepID: step.id, field: .seats, kind: .tooFewSeats) }
            guard from <= mostSeats || sellsToOrganizations else {
                return GroupPriceProblem(stepID: step.id, field: .seats, kind: .tooManySeats)
            }
            guard from > seats else { return GroupPriceProblem(stepID: step.id, field: .seats, kind: .notMoreSeats(seats)) }
            guard let each = step.price, each > 0 else { return GroupPriceProblem(stepID: step.id, field: .price, kind: .noPrice(from)) }
            guard each < price else {
                return GroupPriceProblem(stepID: step.id, field: .price, kind: .notCheaper(currency.format(price)))
            }
            seats = from
            price = each
        }
        return nil
    }
}
