//
//  WaysToPayChangeFactory+Monthly.swift
//  Atlas
//

import Foundation

extension WaysToPayChangeFactory {
    /// Offers it, changes its prices or where it's offered; nil when nothing
    /// changes. Availability goes first: a monthly price before it is
    /// refused.
    func monthly(_ draft: MonthlyPlanDraft) -> PendingChange? {
        let plan = ways.monthly.value ?? MonthlyPlan()
        let territoryIDs = Set(draft.prices.keys)
        guard !territoryIDs.isEmpty else { return nil }
        var requests: [PushRequest] = []
        var restoring: [PushRequest] = []
        if territoryIDs != plan.territoryIDs {
            requests.append(availability(territoryIDs, isEverywhere: draft.isEverywhere, in: plan).request)
            restoring.append(MonthlyPlanAvailability(
                subscriptionID: product.id, availabilityID: plan.availabilityID, territoryIDs: plan.territoryIDs,
                isEverywhere: plan.isOffered && plan.territoryIDs == ways.monthlyTerritoryIDs, was: [String]?.none
            ).request)
        }
        let changed = changedPrices(draft, in: plan)
        for (territoryID, point) in changed {
            requests.append(price(point, in: territoryID, plan: plan, startDay: draft.startDay).request)
            if let old = plan.prices[territoryID] {
                restoring.append(SubscriptionPriceCreateRequest(
                    subscriptionID: product.id, territoryID: territoryID, pricePointID: old.pricePointID, plan: .monthly
                ).request)
            }
        }
        guard !requests.isEmpty else { return nil }
        let old = plan.isOffered
            ? monthlyValue(plan.prices[draft.territoryID]?.price, in: draft.territoryID, count: plan.territoryIDs.count)
            : String(localized: "Off", comment: "kind:label")
        let words = WaysToPayChangeWords(
            old: old, new: monthlyValue(draft.price, in: draft.territoryID, count: territoryIDs.count),
            detail: monthlyDetail(draft, plan: plan, changesPrices: changed.contains { plan.prices[$0.territoryID] != nil }),
            fields: monthlyFields(draft, plan: plan)
        )
        return change(.monthly(draft), words: words, requests: requests, restoring: restoring)
    }

    /// New people can't choose it any more; everything else stays.
    func stopMonthly() -> PendingChange? {
        guard let plan = ways.monthly.value, plan.isOffered else { return nil }
        let old = MonthlyPlanAvailability(
            subscriptionID: product.id, availabilityID: plan.availabilityID, territoryIDs: plan.territoryIDs,
            isEverywhere: plan.territoryIDs == ways.monthlyTerritoryIDs, was: [String]?.none
        )
        let count = WaysToPayText.countries(plan.territoryIDs.count)
        let words = WaysToPayChangeWords(
            old: String(localized: "In \(count)", comment: "kind:label · the value reads “173 countries”"),
            new: String(localized: "Not offered", comment: "kind:label"),
            detail: String(localized: "Stop offering monthly payments in \(count)", comment: "kind:review-row · the value reads “173 countries”"),
            note: Self.finishText
        )
        return change(
            .stopMonthly, words: words, requests: [availability([], isEverywhere: false, in: plan).request], restoring: [old.request]
        )
    }

    /// Takes the later monthly prices away.
    func cancelMonthly() -> PendingChange? {
        guard let plan = ways.monthly.value, let day = plan.nextPrices.values.compactMap(\.startDay).min() else { return nil }
        return cancellation(
            .cancelMonthly, of: plan.nextPrices, plan: .monthly,
            detail: String(localized: "Cancel the monthly prices for \(WaysToPayText.longDay(day)). Today’s stay.", comment: "kind:review-row"),
            old: String(localized: "New prices from \(WaysToPayText.shortDay(day))", comment: "kind:label")
        )
    }

    /// Said wherever it stops being offered.
    static var finishText: String {
        String(localized: "People already paying monthly finish their 12 months.", comment: "kind:hint")
    }

    // MARK: - Private

    private func availability(_ territoryIDs: Set<String>, isEverywhere: Bool, in plan: MonthlyPlan) -> MonthlyPlanAvailability {
        MonthlyPlanAvailability(
            subscriptionID: product.id, availabilityID: plan.availabilityID, territoryIDs: territoryIDs, isEverywhere: isEverywhere,
            was: plan.availabilityID == nil ? nil : plan.territoryIDs
        )
    }

    /// Countries whose price isn't the wanted one, today or on a later day.
    private func changedPrices(_ draft: MonthlyPlanDraft, in plan: MonthlyPlan) -> [(territoryID: String, point: WaysToPayPoint)] {
        draft.prices.sorted { $0.key < $1.key }.compactMap { territoryID, point in
            let isThere = plan.prices[territoryID]?.pricePointID == point.pricePointID && plan.scheduled[territoryID] == nil
            return isThere ? nil : (territoryID, point)
        }
    }

    /// A country's first monthly price has no day: Apple takes it as the
    /// start.
    private func price(_ point: WaysToPayPoint, in territoryID: String, plan: MonthlyPlan, startDay: String?) -> SubscriptionPriceCreateRequest {
        let current = plan.prices[territoryID]
        let next = plan.scheduled[territoryID]?.resource(subscriptionID: product.id, territoryID: territoryID, plan: .monthly)
        return SubscriptionPriceCreateRequest(
            subscriptionID: product.id, territoryID: territoryID, pricePointID: point.pricePointID,
            startDate: current == nil ? nil : startDay, plan: .monthly, note: note(current: current, replacing: next)
        )
    }

    /// "€3.99 a month in Germany, 173 countries".
    private func monthlyValue(_ price: Decimal?, in territoryID: String, count: Int) -> String {
        let countries = WaysToPayText.countries(count)
        guard let price else { return String(localized: "In \(countries)", comment: "kind:label · the value reads “173 countries”") }
        let amount = WaysToPayText.currency(territoryID).format(price)
        return String(
            localized: "\(amount) a month in \(WaysToPayText.sentencePlace(territoryID)), \(countries)",
            comment: "kind:label · the last value reads “173 countries”"
        )
    }

    private func monthlyDetail(_ draft: MonthlyPlanDraft, plan: MonthlyPlan, changesPrices: Bool) -> String {
        let countries = WaysToPayText.countries(draft.prices.count)
        let place = WaysToPayText.sentencePlace(draft.territoryID)
        let amount = draft.price.map(WaysToPayText.currency(draft.territoryID).format) ?? ""
        guard plan.isOffered else {
            return String(
                localized: "Offer it monthly for 12 months in \(countries), \(amount) a month in \(place)",
                comment: "kind:review-row · the first value reads “173 countries”"
            )
        }
        guard changesPrices else {
            return String(
                localized: "Offer it monthly in \(countries) instead of \(plan.territoryIDs.count)",
                comment: "kind:review-row · the first value reads “173 countries”"
            )
        }
        if let day = draft.startDay {
            return String(
                localized: "Monthly prices change on \(WaysToPayText.longDay(day)), \(amount) a month in \(place)", comment: "kind:review-row"
            )
        }
        return String(localized: "Monthly prices change as soon as Apple allows, \(amount) a month in \(place)", comment: "kind:review-row")
    }

    /// Each country the change touches: "Germany", "€3.99 a month".
    private func monthlyFields(_ draft: MonthlyPlanDraft, plan: MonthlyPlan) -> [PendingChangePart] {
        let ids = Set(draft.prices.keys).union(plan.territoryIDs)
        return ids.compactMap { territoryID -> PendingChangePart? in
            let currency = WaysToPayText.currency(territoryID)
            let isOffered = plan.territoryIDs.contains(territoryID)
            let old = isOffered ? plan.prices[territoryID].map { currency.format($0.price) } ?? "—" : String(localized: "Not offered", comment: "kind:label")
            let new = draft.prices[territoryID].map { String(localized: "\(currency.format($0.price)) a month", comment: "kind:label") }
                ?? String(localized: "Not offered", comment: "kind:label")
            let isSame = isOffered && plan.scheduled[territoryID] == nil && draft.prices[territoryID]?.pricePointID == plan.prices[territoryID]?.pricePointID
            guard !isSame else { return nil }
            return PendingChangePart(id: territoryID, title: WaysToPayText.place(territoryID), oldValue: old, newValue: new, source: source)
        }
        .sorted { $0.title < $1.title }
    }
}
