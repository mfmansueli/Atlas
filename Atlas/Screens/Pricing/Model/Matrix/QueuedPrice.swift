//
//  QueuedPrice.swift
//  Atlas
//

import Foundation

/// A territory's price as it waits in Review & Push. The queue is the source
/// of truth, so a row shows this after navigating away or relaunching, and
/// goes back to today's price when the change is discarded.
struct QueuedPrice: Hashable, Sendable {
    var changeID: PendingChange.ID
    var price: Decimal
    var pricePointID: String?
    var source: ChangeSource
    /// It sets no price: it takes away the one scheduled for later, and
    /// `price` is today's, which stays.
    var cancelsScheduled = false

    /// Reads a queued price change back, or nil if it isn't one Atlas wrote.
    init?(change: PendingChange, territory: Territory) {
        guard let price = CurrencyFormat.forCurrency(territory.currencyCode).parse(change.newValue) else { return nil }
        changeID = change.id
        self.price = price
        source = change.source
        pricePointID = change.requests.first.flatMap(SubscriptionPriceCreateRequest.init)?.pricePointID
        cancelsScheduled = change.cancelsScheduledPrice
    }

    init(changeID: PendingChange.ID, price: Decimal, pricePointID: String?, source: ChangeSource) {
        self.changeID = changeID
        self.price = price
        self.pricePointID = pricePointID
        self.source = source
    }

    /// A hand edit wins over the strategy; suggestions and restores don't.
    var isManual: Bool {
        switch source {
        case .you, .restore, .assistant: true
        case .suggestion, .builtInSuggestion, .aiProvider, .machineTranslation: false
        }
    }
}
