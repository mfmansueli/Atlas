//
//  LivePricingServices+WaysToPay.swift
//  Atlas
//

import Foundation

/// The other ways to pay a subscription, as a price sheet needs them: a new
/// price in Prices by Country takes the steps for groups along and stays in
/// step with the monthly payments.
extension LivePricingServices {
    /// Each country's steps for groups, where today's price or the next one
    /// has them. Steps that can't be read stay nil: nothing is set there.
    func groupPrices(
        in prices: LivePricingMapper.SubscriptionPrices, subscriptionID: String, today: String
    ) async -> [String: CountryGroupPrices] {
        let territoryIDs = SubscriptionPriceReading.groupPriceTerritoryIDs(prices.data, today: today)
        guard !territoryIDs.isEmpty else { return [:] }
        let steps = try? await SubscriptionPriceTierReader(subscriptionID: subscriptionID).steps(via: client)
        let current = SubscriptionPriceReading.current(prices.data, today: today)
        let scheduled = SubscriptionPriceReading.scheduled(prices.data, today: today)
        return territoryIDs.reduce(into: [:]) { result, id in
            let now = steps.flatMap { steps in current[id].flatMap { SubscriptionPriceTierReader.steps(of: $0, in: steps) } }
            result[id] = CountryGroupPrices(steps: now, nextDay: scheduled[id]?.attributes.startDate)
        }
    }

    /// Today's monthly payment where people can choose it. A plan the
    /// person stopped keeps its prices, so its countries are read too; when
    /// they can't be, every price counts.
    func monthlyPlan(
        in prices: LivePricingMapper.SubscriptionPrices, subscriptionID: String, commission: Commission, today: String
    ) async -> [String: PricePoint] {
        let monthly = LivePricingMapper.currentPrices(prices, plan: .monthly, commission: commission, today: today)
        guard !monthly.isEmpty else { return [:] }
        guard let plans = try? await SubscriptionAvailabilityReader(subscriptionID: subscriptionID).plans(via: client, note: { _ in }),
              let plan = plans.first(where: { $0.plan == .monthly }),
              let territories = try? await PushPagedRead.resources(at: plan.territoriesPath, via: client, note: { _ in })
        else { return monthly }
        let offered = Set(territories.data.compactMap { $0["id"] as? String })
        return monthly.filter { offered.contains($0.key) }
    }
}
