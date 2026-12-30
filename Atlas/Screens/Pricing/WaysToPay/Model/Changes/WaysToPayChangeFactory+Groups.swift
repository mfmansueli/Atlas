//
//  WaysToPayChangeFactory+Groups.swift
//  Atlas
//

import Foundation

extension WaysToPayChangeFactory {
    /// Sets, changes or removes the steps in every country of the draft; nil
    /// when nothing changes. A price and its steps are one unit for Apple:
    /// each country gets its price of today again, with the new steps.
    func groups(_ draft: GroupPricesDraft) -> PendingChange? {
        var requests: [PushRequest] = []
        var restoring: [PushRequest] = []
        for (territoryID, steps) in draft.countries.sorted(by: { $0.key < $1.key }) {
            guard let current = ways.prices[territoryID] else { continue }
            let next = ways.scheduledGroups[territoryID]
            guard steps != current.steps || next != nil else { continue }
            requests.append(SubscriptionPriceCreateRequest(
                subscriptionID: product.id, territoryID: territoryID, pricePointID: current.pricePointID,
                preserveCurrentPrice: Self.keepsPrices(from: current.steps, to: steps, first: current.price),
                startDate: draft.startDay, steps: steps,
                note: note(current: current, replacing: next?.resource(subscriptionID: product.id, territoryID: territoryID, plan: .upfront))
            ).request)
            restoring.append(SubscriptionPriceCreateRequest(
                subscriptionID: product.id, territoryID: territoryID, pricePointID: current.pricePointID,
                preserveCurrentPrice: Self.keepsPrices(from: steps, to: current.steps, first: current.price), steps: current.steps
            ).request)
        }
        guard !requests.isEmpty else { return nil }
        let words = WaysToPayChangeWords(
            old: stepsValue(ways.prices[draft.territoryID]?.steps ?? []), new: stepsValue(draft.steps),
            detail: groupsDetail(draft), note: draft.isRemoval ? Self.unlocksText : Self.locksText, fields: groupFields(draft)
        )
        return change(.groups(draft), words: words, requests: requests, restoring: restoring)
    }

    /// Takes the later group prices away.
    func cancelGroups() -> PendingChange? {
        let scheduled = ways.scheduledGroups
        guard let day = scheduled.values.compactMap(\.startDay).min() else { return nil }
        return cancellation(
            .cancelGroups, of: scheduled, plan: .upfront,
            detail: String(localized: "Cancel the group prices for \(WaysToPayText.longDay(day)). Today’s stay.", comment: "kind:review-row"),
            old: String(localized: "New prices from \(WaysToPayText.shortDay(day))", comment: "kind:label")
        )
    }

    /// Apple lets people keep what they pay only when nobody would pay less:
    /// a change that lowers any seat's price reaches everyone.
    static func keepsPrices(from old: [GroupPriceStep], to new: [GroupPriceStep], first: Decimal) -> Bool {
        func price(_ seat: Int, _ steps: [GroupPriceStep]) -> Decimal {
            steps.last { $0.fromSeats <= seat }?.price ?? first
        }
        let seats = Set((old + new).map(\.fromSeats))
        return seats.contains { price($0, new) > price($0, old) } && seats.allSatisfy { price($0, new) >= price($0, old) }
    }

    /// Said before a change is queued and in Review & Push: App Store
    /// Connect's website can't change prices of a subscription with steps.
    static var locksText: String {
        String(localized: "After this, change its prices in Atlas. App Store Connect can’t.", comment: "kind:hint")
    }

    static var unlocksText: String {
        String(localized: "Once this starts everywhere, App Store Connect can change its prices again.", comment: "kind:hint")
    }

    // MARK: - Private

    private func stepsValue(_ steps: [GroupPriceStep]) -> String {
        steps.isEmpty
            ? String(localized: "Every seat costs the same", comment: "kind:label")
            : String(localized: "Lower from \(WaysToPayText.seats(steps)) seats", comment: "kind:label")
    }

    private func groupsDetail(_ draft: GroupPricesDraft) -> String {
        let isNew = !ways.hasGroupPrices
        if draft.isRemoval {
            return draft.startDay.map {
                String(localized: "Remove the group prices on \(WaysToPayText.longDay($0)). Every seat costs the same again.", comment: "kind:review-row")
            } ?? String(localized: "Remove the group prices. Every seat costs the same again.", comment: "kind:review-row")
        }
        if isNew, draft.startDay == nil {
            return String(localized: "Lower prices from \(WaysToPayText.seats(draft.steps)) seats", comment: "kind:review-row")
        }
        if let day = draft.startDay {
            return isNew
                ? String(
                    localized: "Lower prices from \(WaysToPayText.seats(draft.steps)) seats, from \(WaysToPayText.longDay(day))",
                    comment: "kind:review-row"
                )
                : String(
                    localized: "Group prices change on \(WaysToPayText.longDay(day)). The first seat stays the same.", comment: "kind:review-row"
                )
        }
        return String(localized: "Group prices change as soon as Apple allows. The first seat stays the same.", comment: "kind:review-row")
    }

    /// Each step: "From 10 seats", "$31.99" → "$29.99", in the country the
    /// person set them in.
    private func groupFields(_ draft: GroupPricesDraft) -> [PendingChangePart] {
        let currency = WaysToPayText.currency(draft.territoryID)
        let old = ways.prices[draft.territoryID]?.steps ?? []
        let seats = Set((old + draft.steps).map(\.fromSeats)).sorted()
        return seats.map { from in
            let was = old.first { $0.fromSeats == from }?.price
            let now = draft.steps.first { $0.fromSeats == from }?.price
            return PendingChangePart(
                id: "seats.\(from)", title: String(localized: "From \(from) seats", comment: "kind:label"),
                oldValue: was.map(currency.format) ?? "—",
                newValue: now.map(currency.format) ?? String(localized: "Removed", comment: "kind:label"), source: source
            )
        }
    }
}
