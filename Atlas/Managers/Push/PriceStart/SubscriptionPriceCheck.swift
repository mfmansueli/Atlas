//
//  SubscriptionPriceCheck.swift
//  Atlas
//

import Foundation

/// Reads one territory's prices right before a price change goes, and picks
/// today's the way Pricing does (`SubscriptionPriceReading`). A change's
/// `ConflictCheck` names the read; the generic one takes the first price of
/// the answer, which can be one kept for earlier subscribers.
struct SubscriptionPriceCheck: Hashable, Sendable {
    var subscriptionID: String
    var territoryID: String

    init(subscriptionID: String, territoryID: String) {
        self.subscriptionID = subscriptionID
        self.territoryID = territoryID
    }

    /// The price read a check makes, including one queued by an earlier
    /// Atlas; nil for any other check.
    init?(_ check: ConflictCheck) {
        let parts = check.path.split(separator: "?", maxSplits: 1)
        guard parts.count == 2 else { return nil }
        let path = parts[0].split(separator: "/")
        guard path.count == 4, path[0] == "v1", path[1] == "subscriptions", path[3] == "prices",
              let filter = parts[1].split(separator: "&").first(where: { $0.hasPrefix(Self.territoryFilter) })
        else { return nil }
        self.init(subscriptionID: String(path[2]), territoryID: String(filter.dropFirst(Self.territoryFilter.count)))
    }

    private static let territoryFilter = "filter%5Bterritory%5D="

    /// `GET` every price of the territory, with its point and tiers.
    var path: String {
        "/v1/subscriptions/\(subscriptionID)/prices?\(Self.territoryFilter)\(territoryID)"
            + "&include=subscriptionPricePoint,territory,additionalPriceTiers"
            + "&fields%5BsubscriptionPricePoints%5D=customerPrice&fields%5Bterritories%5D=currency&limit=200"
    }

    /// Today's price in the answer, as App Store Connect writes it ("4.99").
    func currentPrice(in data: Data, today: Date) -> String? {
        guard let document = Self.document(data),
              let point = SubscriptionPriceReading.current(document.data, today: AnalyticsDay(today).iso)[territoryID]?.related("subscriptionPricePoint")
        else { return nil }
        return document.includedByKey()[point]?.attributes?.customerPrice
    }

    /// Why the change can't go as the territory is now. `putBack` is the
    /// scheduled price an earlier try of it deleted and made again.
    func stop(_ change: PendingChange, putBack: String? = nil, in data: Data, today: Date) -> SubscriptionPriceStop? {
        guard let document = Self.document(data) else { return nil }
        let day = AnalyticsDay(today).iso
        if SubscriptionPriceReading.groupPriceTerritoryIDs(document.data, today: day).contains(territoryID),
           !keepsSteps(change, in: document, today: day)
        {
            return .groupPrices(territoryID: territoryID)
        }
        guard let scheduled = SubscriptionPriceReading.scheduled(document.data, today: day)[territoryID],
              scheduled.id != putBack, !change.takesAway(scheduled.id, territoryID: territoryID)
        else { return nil }
        return .scheduledMeanwhile(territoryID: territoryID, day: scheduled.attributes.startDate ?? "")
    }

    /// Whether the change sends the price with as many steps, from the same
    /// seats, as the territory has: then none is lost.
    private func keepsSteps(_ change: PendingChange, in document: PricingAPIDocument<SubscriptionPriceAttributes>, today: String) -> Bool {
        let sent = change.requests.compactMap(SubscriptionPriceCreateRequest.init).first { $0.territoryID == territoryID }?.steps.map(\.fromSeats) ?? []
        guard !sent.isEmpty, let current = SubscriptionPriceReading.current(document.data, today: today)[territoryID] else { return false }
        let tiers = (document.included ?? []).filter { $0.type == SubscriptionPriceCreateRequest.stepType }
        let seats = current.relatedAll("additionalPriceTiers").compactMap { tier in tiers.first { $0.id == tier.id }?.attributes?.minQuantity }
        return seats.sorted() == sent.sorted()
    }

    private static func document(_ data: Data) -> PricingAPIDocument<SubscriptionPriceAttributes>? {
        try? JSONDecoder().decode(PricingAPIDocument<SubscriptionPriceAttributes>.self, from: data)
    }
}
