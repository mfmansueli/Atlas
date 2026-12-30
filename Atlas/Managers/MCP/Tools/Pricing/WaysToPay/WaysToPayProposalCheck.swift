//
//  WaysToPayProposalCheck.swift
//  Atlas
//

import Foundation

/// What `propose_ways_to_pay` refuses, each with how to fix it: Apple's own
/// rules for paying monthly and for group prices, and texts that promise
/// money.
enum WaysToPayProposalCheck {
    /// Words that promise money. Nobody knows what a price will bring.
    static let promises: Set<String> = [
        "earn", "earns", "earning", "earnings", "income", "profit", "profits", "revenue", "revenues", "proceeds", "guarantee", "guaranteed",
        "guarantees",
    ]

    /// The title's and why's limits, words and promises.
    static func textRefusal(title: String, why: String, details: String?) -> String? {
        if let refusal = PriceTestProposalCheck.textRefusal(title: title, why: why) { return refusal }
        for (field, text) in [("title", title), ("why", why), ("details", details ?? "")] {
            let words = Set(text.lowercased().split { !$0.isLetter }.map(String.init))
            if let word = words.intersection(promises).min() {
                return String(
                    localized: "\(field) says “\(word)”. Atlas never promises money: say what people do today and what they could choose.",
                    comment: "kind:error"
                )
            }
        }
        return nil
    }

    // MARK: - Paying monthly

    /// Whether the subscription can be paid monthly at all, and nothing is
    /// in the way.
    static func monthlyRefusal(_ ways: WaysToPay, product: PricingProduct, yearly: PricingProduct?) -> String? {
        guard ways.isYearly else {
            return yearly.map {
                String(
                    localized: "Only a 1-year subscription can be paid monthly for 12 months. Propose it for \($0.name) (\($0.id)).",
                    comment: "kind:error"
                )
            } ?? String(localized: "Only a 1-year subscription can be paid monthly for 12 months, and this group has none.", comment: "kind:error")
        }
        guard case let .read(plan) = ways.monthly else {
            return String(localized: "\(product.name)’s monthly payments couldn’t be read, so nothing is suggested. Try again later.", comment: "kind:error")
        }
        guard !ways.monthlyTerritoryIDs.isEmpty else {
            return String(
                localized: "Apple doesn’t offer monthly payments in any country \(product.name) is sold in. Propose steps for groups instead.",
                comment: "kind:error"
            )
        }
        guard let day = plan.nextPrices.values.compactMap(\.startDay).min() else { return nil }
        return scheduledRefusal(day)
    }

    /// The countries that can't be in it.
    static func countriesRefusal(_ ids: [String], ways: WaysToPay) -> String? {
        let wrong = Set(ids).subtracting(ways.monthlyTerritoryIDs).sorted()
        guard !wrong.isEmpty else {
            return ids.isEmpty ? String(localized: "territories is empty. Leave it out for everywhere Apple allows.", comment: "kind:error") : nil
        }
        let names = wrong.map(WaysToPayText.place).formatted(.list(type: .and))
        return wrong.allSatisfy(MonthlyPlanRule.notOffered.contains)
            ? String(localized: "Apple doesn’t offer monthly payments in \(names). Leave it out.", comment: "kind:error")
            : String(localized: "It can’t be offered in \(names): not sold there, or not by Apple. Leave it out.", comment: "kind:error")
    }

    /// The month's price in one country: Apple's rule, then Apple's prices.
    static func monthlyPriceRefusal(_ price: Decimal, yearly: Decimal, points: [PricePoint], currency: CurrencyFormat) -> String? {
        if let problem = MonthlyPlanRule.problem(price, yearly: yearly, currency: currency) {
            guard let lowest = points.first, let highest = points.last else { return problem }
            let range = "\(currency.format(lowest.customerPrice))–\(currency.format(highest.customerPrice))"
            return String(localized: "\(problem) Apple’s range is \(range).", comment: "kind:error · a whole sentence, then the range")
        }
        return pointRefusal(price, points: points, currency: currency)
    }

    // MARK: - Groups

    static func groupsRefusal(_ ways: WaysToPay, product: PricingProduct) -> String? {
        guard ways.sellsSeats else {
            return ways.isFamilySharable
                ? String(
                    localized: "Family Sharing is on for \(product.name), so Apple doesn’t sell several seats of it. Nothing to propose here.",
                    comment: "kind:error"
                )
                : String(localized: "Buying several seats is turned off for \(product.name) in App Store Connect.", comment: "kind:error")
        }
        guard ways.groupsFailure == nil else {
            return String(localized: "\(product.name)’s group prices couldn’t be read, so nothing is suggested. Try again later.", comment: "kind:error")
        }
        if let day = ways.scheduledGroups.values.compactMap(\.startDay).min() { return scheduledRefusal(day) }
        guard let first = ways.plainScheduledTerritoryIDs.min(), let day = ways.scheduled[first]?.startDay else { return nil }
        return String(
            localized: """
            \(WaysToPayText.startingPlace(first)) has a new price from \(WaysToPayText.day(day)), and Apple keeps one new price per country. \
            Propose it after that day.
            """,
            comment: "kind:error"
        )
    }

    /// The steps against Apple's rules, naming the one to fix.
    static func stepsRefusal(
        _ steps: [WaysToPaySuggestion.Step], first: Decimal, points: [PricePoint], currency: CurrencyFormat, sellsToOrganizations: Bool
    ) -> String? {
        guard !steps.isEmpty else {
            return String(localized: "steps is empty. Send at least one, e.g. {fromSeats: 2, price: 35.99}.", comment: "kind:error")
        }
        let drafts = steps.map { GroupPriceDraftStep(fromSeats: $0.fromSeats, price: $0.price) }
        if let problem = GroupPriceRule.problem(in: drafts, first: first, currency: currency, sellsToOrganizations: sellsToOrganizations) {
            let index = drafts.firstIndex { $0.id == problem.stepID } ?? 0
            return "steps[\(index)]: \(problem.text)"
        }
        for (index, step) in steps.enumerated() {
            if let refusal = pointRefusal(step.price, points: points, currency: currency) { return "steps[\(index)]: \(refusal)" }
        }
        return nil
    }

    // MARK: - Both

    /// A price Apple doesn't have there, with the ones around it.
    static func pointRefusal(_ price: Decimal, points: [PricePoint], currency: CurrencyFormat) -> String? {
        guard !points.contains(where: { $0.customerPrice == price }) else { return nil }
        let prices = points.map(\.customerPrice).sorted()
        let near = [prices.last { $0 < price }, prices.first { $0 > price }].compactMap(\.self).map(currency.format)
        guard !near.isEmpty else {
            return String(localized: "Apple’s prices for that country didn’t load. Try again later.", comment: "kind:error")
        }
        return String(
            localized: "\(currency.format(price)) isn’t one of Apple’s prices there. The closest are \(near.formatted(.list(type: .and))).",
            comment: "kind:error"
        )
    }

    private static func scheduledRefusal(_ day: String) -> String {
        String(
            localized: "New prices start on \(WaysToPayText.day(day)), and Apple keeps one new price per country. Propose it after that day.",
            comment: "kind:error"
        )
    }
}
