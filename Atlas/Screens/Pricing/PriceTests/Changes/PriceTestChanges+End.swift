//
//  PriceTestChanges+End.swift
//  Atlas
//

import Foundation

extension PriceTestChanges {
    /// End Test Early: the old prices as soon as Apple allows, people who
    /// paid the test price keeping it. End Test and Set: the same in the
    /// other countries, and the new price in that one. A test price that
    /// hasn't started is taken away, and so is an old one scheduled for day
    /// 28: Apple keeps one per country.
    static func end(
        _ test: PriceTest,
        ending: PriceTestEnding,
        pricePointID: String?,
        appID: StoreApp.ID,
        source: ChangeSource = .you,
        at date: Date = .now
    ) -> PendingChange {
        let others = test.countries.filter { $0.territoryID != ending.territoryID }
        var requests = others.compactMap { oldPrice($0, of: test) }
        var blocked: String?
        if let territoryID = ending.territoryID, ending.price != nil, let country = test.country(territoryID) {
            if let pricePointID {
                requests.append(newPrice(pricePointID, in: country, of: test))
            } else {
                blocked = missingPoints(1)
            }
        }
        let missing = others.count { $0.oldPricePointID == nil }
        if missing > 0 { blocked = missingPoints(missing) }
        let started = test.hasStarted(on: date)
        var change = PendingChange(
            id: changeID(.end, testID: test.id),
            appID: appID,
            section: .subscriptionPricing,
            group: group(test),
            groupID: test.productID,
            groupNote: String(localized: "Ends the test: no result", comment: "kind:label"),
            title: String(localized: "End the \(test.title)", comment: "kind:title"),
            oldValue: test.step.title,
            newValue: String(localized: "Old prices", comment: "kind:label"),
            source: source,
            blockedReason: blocked,
            requests: requests,
            createdAt: date
        )
        var fields = others.map { field($0, new: $0.oldPrice, old: $0.testPrice) }
        if let territoryID = ending.territoryID, let price = ending.price, let country = test.country(territoryID) {
            fields.insert(field(country, new: price, old: country.testPrice), at: 0)
        }
        change.creation = PendingCreation(
            id: "\(prefix)end.\(test.id)",
            title: String(localized: "Pricing · \(test.productName) · End the \(test.title)", comment: "kind:title"),
            detail: started
                ? String(localized: "The old prices come back in \(others.count) countries when you push. No result.", comment: "kind:sheet-body")
                : String(localized: "The test price never starts in \(others.count) countries. No result.", comment: "kind:sheet-body"),
            source: source,
            fields: fields
        )
        return change
    }

    // MARK: - Private

    /// The old price now. Before the test price starts, taking that away is
    /// enough; the push sends the old price instead once it has.
    private static func oldPrice(_ country: PriceTestCountry, of test: PriceTest) -> PushRequest? {
        guard let id = country.oldPricePointID else { return nil }
        let isTestScheduled = country.scheduled?.pricePointID == country.testPricePointID
        let old = SubscriptionPriceCreateRequest(
            subscriptionID: test.productID, territoryID: country.territoryID, pricePointID: id,
            note: isTestScheduled ? nil : country.scheduled.map { .init(replaces: $0) }
        )
        guard isTestScheduled, let scheduled = country.scheduled else { return old.request }
        return ScheduledPriceRemoval(price: scheduled, whenStarted: old).request
    }

    private static func newPrice(_ pointID: String, in country: PriceTestCountry, of test: PriceTest) -> PushRequest {
        SubscriptionPriceCreateRequest(
            subscriptionID: test.productID, territoryID: country.territoryID, pricePointID: pointID,
            note: country.scheduled.map { .init(replaces: $0) }
        ).request
    }
}
