//
//  WaysToPay.swift
//  Atlas
//

import Foundation

/// How people can pay for one subscription, as App Store Connect has it:
/// all at once, monthly for 12 months, and with lower prices for groups.
struct WaysToPay: Hashable, Sendable {
    var subscriptionID: String
    /// Only a 1-year subscription can be paid monthly for 12 months.
    var isYearly: Bool
    /// Approved: a new price starts on a day, never at once.
    var isOnAppStore: Bool
    var isFamilySharable: Bool
    /// Whether one person can buy several seats (`multiSeatStatus`).
    var sellsSeats: Bool
    /// Sold through Apple Business or Apple School Manager too, whose
    /// customers can buy more than 100 seats.
    var sellsToOrganizations: Bool
    /// Countries the subscription is sold in.
    var territoryIDs: Set<String>
    /// Today's price paid all at once, with its steps for groups.
    var prices: [String: WaysToPayPrice]
    /// The same for a later day.
    var scheduled: [String: WaysToPayPrice]
    var monthly: WaysToPayPart<MonthlyPlan>
    /// Why the steps couldn't be read, when some price has them.
    var groupsFailure: AppleErrorCopy?

    /// Countries with steps today.
    var groupTerritoryIDs: Set<String> {
        Set(prices.filter { !$0.value.steps.isEmpty }.keys)
    }

    var hasGroupPrices: Bool { !groupTerritoryIDs.isEmpty }

    /// Later prices that are about groups: they have steps, or take today's
    /// away.
    var scheduledGroups: [String: WaysToPayPrice] {
        scheduled.filter { !$0.value.steps.isEmpty || prices[$0.key]?.steps.isEmpty == false }
    }

    /// Countries whose price itself changes on a later day, without steps.
    var plainScheduledTerritoryIDs: Set<String> {
        Set(scheduled.keys).subtracting(scheduledGroups.keys)
    }

    /// Where Apple allows paying monthly: everywhere it's sold and has a
    /// yearly price, but the countries Apple leaves out.
    var monthlyTerritoryIDs: Set<String> {
        territoryIDs.intersection(prices.keys).subtracting(MonthlyPlanRule.notOffered)
    }
}
