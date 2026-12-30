//
//  PriceTestChanges.swift
//  Atlas
//

import Foundation

/// A price test in Review & Push (board 76), one `POST
/// /v1/subscriptionPrices` per country in each item: its start with the
/// test price, then the old prices for day 28 in an item of their own
/// (`comeBack`), since Apple keeps one scheduled price per country. Ending a
/// test is another item (`end`).
enum PriceTestChanges {
    enum Kind: String, Sendable {
        case start
        /// The old prices, for day 28.
        case comeBack = "return"
        case end
    }

    static let prefix = "pricetest."

    static func changeID(_ kind: Kind, testID: PriceTest.ID) -> PendingChange.ID {
        "\(prefix)\(kind.rawValue).\(testID)"
    }

    /// "pricetest.start.<id>" → start, id.
    static func reading(_ changeID: PendingChange.ID) -> (kind: Kind, testID: PriceTest.ID)? {
        guard changeID.hasPrefix(prefix) else { return nil }
        let rest = changeID.dropFirst(prefix.count)
        guard let dot = rest.firstIndex(of: "."), let kind = Kind(rawValue: String(rest[..<dot])) else { return nil }
        let id = String(rest[rest.index(after: dot)...])
        return id.isEmpty ? nil : (kind, id)
    }

    static func owns(_ change: PendingChange) -> Bool {
        reading(change.id) != nil
    }

    // MARK: - Start

    /// The test price in every country. A raise keeps existing subscribers
    /// on their price; a decrease lets those who renew pay it.
    static func start(_ test: PriceTest, appID: StoreApp.ID, source: ChangeSource, at date: Date = .now) -> PendingChange {
        var requests: [PushRequest] = []
        var missing = 0
        for country in test.countries {
            // Without the old price's point there'd be no way back.
            guard let testID = country.testPricePointID, country.oldPricePointID != nil else {
                missing += 1
                continue
            }
            requests.append(SubscriptionPriceCreateRequest(
                subscriptionID: test.productID, territoryID: country.territoryID, pricePointID: testID, preserveCurrentPrice: country.isRaise
            ).request)
        }
        var change = PendingChange(
            id: changeID(.start, testID: test.id),
            appID: appID,
            section: .subscriptionPricing,
            group: group(test),
            groupID: test.productID,
            groupNote: String(localized: "28 days, then the old prices in a second push", comment: "kind:label"),
            title: test.title,
            oldValue: String(localized: "Today’s prices", comment: "kind:label"),
            newValue: test.step.title,
            deltaPercent: percent(test.step),
            source: source,
            blockedReason: missing > 0 ? missingPoints(missing) : nil,
            requests: requests,
            restoreRequests: oldPrices(test, preserving: true),
            createdAt: date
        )
        change.creation = PendingCreation(
            id: "\(prefix)\(test.id)",
            title: rowTitle(test),
            detail: startLine(test),
            source: source,
            fields: test.countries.map { field($0, new: $0.testPrice) }
        )
        return change
    }

    /// "14 countries 20% lower for 28 days. Once it starts, the old prices
    /// wait here for a second push."
    static func startLine(_ test: PriceTest) -> String {
        let count = test.countries.count
        return String(
            localized: "\(count) countries \(test.step.phrase) for 28 days. Once it starts, the old prices wait here for a second push.",
            comment: "kind:sheet-body"
        )
    }

    /// "Pricing · Lumen Plus Annual · Europe price test".
    static func rowTitle(_ test: PriceTest) -> String {
        String(localized: "Pricing · \(test.productName) · \(test.title)", comment: "kind:title")
    }

    // MARK: - Parts

    static func group(_ test: PriceTest) -> String {
        String(localized: "Subscription Pricing · \(test.productName)", comment: "kind:label")
    }

    private static func percent(_ step: PriceTestStep) -> Int? {
        if case let .percent(value) = step { return value }
        return nil
    }

    /// The old prices as soon as Apple allows, the undo of a start.
    private static func oldPrices(_ test: PriceTest, preserving: Bool) -> [PushRequest] {
        test.countries.compactMap { country in
            country.oldPricePointID.map { id in
                SubscriptionPriceCreateRequest(
                    subscriptionID: test.productID, territoryID: country.territoryID, pricePointID: id, preserveCurrentPrice: preserving
                ).request
            }
        }
    }

    static func field(_ country: PriceTestCountry, new: Decimal, old: Decimal? = nil) -> PendingChangePart {
        PendingChangePart(
            id: country.territoryID + ".priceTest",
            title: TerritoryCatalog.standard.territory(alpha3: country.territoryID)?.name ?? country.territoryID,
            oldValue: country.currency.format(old ?? country.oldPrice),
            newValue: country.currency.format(new),
            source: .you
        )
    }

    static func missingPoints(_ count: Int) -> String {
        count == 1
            ? String(localized: "Apple’s price point for 1 country isn’t loaded. Refresh, then set it up again.", comment: "kind:error")
            : String(localized: "Apple’s price points for \(count) countries aren’t loaded. Refresh, then set it up again.", comment: "kind:error")
    }
}
