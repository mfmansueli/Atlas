//
//  ScheduledPriceRemoval.swift
//  Atlas
//

import Foundation

/// Takes away a price that hasn't started: Cancel on a scheduled price, and
/// the undo of one a push scheduled. Queued as its `DELETE` with a body only
/// the push reads, so what the delete takes can be put back.
struct ScheduledPriceRemoval: Codable, Hashable, Sendable {
    var price: ScheduledSubscriptionPrice
    /// What goes instead once the price has started, since Apple doesn't
    /// delete one in effect: the price from before it. Nil when there's
    /// nothing to send then, and the push says so.
    var whenStarted: SubscriptionPriceCreateRequest?
    /// Once started it stays, and that's fine: an undo that also stops
    /// offering what the price is for. Nil says so in the push instead.
    var staysOnceStarted: Bool?

    init(price: ScheduledSubscriptionPrice, whenStarted: SubscriptionPriceCreateRequest? = nil, staysOnceStarted: Bool? = nil) {
        self.price = price
        self.whenStarted = whenStarted
        self.staysOnceStarted = staysOnceStarted
    }

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        guard request.method == .delete, request.path.hasPrefix(SubscriptionPriceCreateRequest.path + "/"), let body = request.body,
              let decoded = try? JSONDecoder().decode(Self.self, from: body)
        else { return nil }
        self = decoded
    }

    /// The queued request.
    var request: PushRequest {
        var request = price.deletion
        request.body = try? JSONEncoder().encode(self)
        return request
    }
}
