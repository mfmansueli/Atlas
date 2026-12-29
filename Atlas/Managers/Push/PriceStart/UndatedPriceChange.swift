//
//  UndatedPriceChange.swift
//  Atlas
//

import Foundation

/// A `POST /v1/subscriptionPrices` with no `startDate`, "as soon as Apple
/// allows". Apple reads it as the subscription's first price, so once the
/// subscription is approved it's refused, and only a dated one goes in.
struct UndatedPriceChange {
    private let request: PushRequest
    private let body: SubscriptionPriceCreateRequest

    /// nil for any other request, and for a price with a start day.
    init?(_ request: PushRequest) {
        guard request.method == .post, request.path == "/v1/subscriptionPrices", let data = request.body,
              let body = try? JSONDecoder().decode(SubscriptionPriceCreateRequest.self, from: data),
              body.data.attributes.startDate == nil
        else { return nil }
        self.request = request
        self.body = body
    }

    var subscriptionID: String { body.data.relationships.subscription.data.id }
    var preservesCurrentPrice: Bool { body.data.attributes.preserveCurrentPrice }

    /// The same price, starting on `day` ("2026-12-30").
    func starting(on day: String) throws -> PushRequest {
        var dated = body
        dated.data.attributes.startDate = day
        return try PushRequest.json(request.method, request.path, dated)
    }
}
