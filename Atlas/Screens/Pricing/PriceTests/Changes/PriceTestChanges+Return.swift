//
//  PriceTestChanges+Return.swift
//  Atlas
//

import Foundation

extension PriceTestChanges {
    /// The old prices from day 28, a push of its own once the test price has
    /// started. After a raise everyone pays the old price again; after a
    /// decrease people keep the test price when the person chose so. Pushed
    /// after day 28, they start as soon as Apple allows.
    static func comeBack(_ test: PriceTest, appID: StoreApp.ID, at date: Date = .now) -> PendingChange {
        let day = test.returnDay
        let countries = test.countries.filter { $0.oldPricePointID != nil }
        let requests = countries.map { country in
            price(country, of: test, pointID: country.oldPricePointID, keeps: !country.isRaise && test.keepsTestPrice, startDay: day)
        }
        let undo = countries.filter { $0.testPricePointID != nil }.map { country in
            price(country, of: test, pointID: country.testPricePointID, keeps: true, startDay: nil)
        }
        let missing = test.countries.count - countries.count
        var change = PendingChange(
            id: changeID(.comeBack, testID: test.id),
            appID: appID,
            section: .subscriptionPricing,
            group: group(test),
            groupID: test.productID,
            groupNote: String(localized: "Without this push the test price stays", comment: "kind:label"),
            title: String(localized: "End of the \(test.title)", comment: "kind:title"),
            oldValue: test.step.title,
            newValue: String(localized: "Old prices", comment: "kind:label"),
            source: .you,
            blockedReason: missing > 0 ? missingPoints(missing) : nil,
            requests: requests,
            restoreRequests: undo,
            createdAt: date
        )
        change.creation = PendingCreation(
            id: "\(prefix)return.\(test.id)",
            title: String(localized: "Pricing · \(test.productName) · End of the \(test.title)", comment: "kind:title"),
            detail: returnLine(test),
            source: .you,
            fields: test.countries.map { field($0, new: $0.oldPrice, old: $0.testPrice) }
        )
        return change
    }

    /// "14 countries go back to their old prices on Dec 23, 2026. Without
    /// this push the test price stays."
    static func returnLine(_ test: PriceTest) -> String {
        let count = test.countries.count
        let day = test.endsOn.map(PricingText.date) ?? ""
        return String(
            localized: "\(count) countries go back to their old prices on \(day). Without this push the test price stays.",
            comment: "kind:sheet-body"
        )
    }

    private static func price(_ country: PriceTestCountry, of test: PriceTest, pointID: String?, keeps: Bool, startDay: String?) -> PushRequest {
        SubscriptionPriceCreateRequest(
            subscriptionID: test.productID, territoryID: country.territoryID, pricePointID: pointID ?? "", preserveCurrentPrice: keeps,
            startDate: startDay, note: startDay == nil ? nil : .init(startsSoonestOncePassed: true)
        ).request
    }
}
