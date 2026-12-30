//
//  MonthlyPlan.swift
//  Atlas
//

import Foundation

/// "Pay monthly, stay 12 months" as App Store Connect has it.
struct MonthlyPlan: Hashable, Sendable {
    /// The `subscriptionPlanAvailabilities` resource; nil when it was never
    /// set up. One that's there with no countries is stopped.
    var availabilityID: String?
    /// Where new people can choose it.
    var territoryIDs: Set<String> = []
    /// Today's price of each month, by territory; a stopped plan keeps its
    /// prices.
    var prices: [String: WaysToPayPrice] = [:]
    /// The prices for a later day.
    var scheduled: [String: WaysToPayPrice] = [:]

    var isOffered: Bool { !territoryIDs.isEmpty }

    /// The later prices that matter: where it's offered.
    var nextPrices: [String: WaysToPayPrice] {
        scheduled.filter { territoryIDs.contains($0.key) }
    }
}
