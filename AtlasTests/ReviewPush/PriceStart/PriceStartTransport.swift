//
//  PriceStartTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// Answers subscription prices the way App Store Connect does: an approved
/// subscription's price needs a start day, no earlier than `earliest`.
final class PriceStartTransport: PushTransport {
    private let approved: Set<String>
    private let earliest: String
    private let state = Mutex<(sent: [SubscriptionPriceCreateRequest], taken: [SubscriptionPriceCreateRequest])>(([], []))

    init(approved: Set<String>, earliest: String) {
        self.approved = approved
        self.earliest = earliest
    }

    var sent: [SubscriptionPriceCreateRequest] { state.withLock { $0.sent } }
    /// What Apple accepted.
    var taken: [SubscriptionPriceCreateRequest] { state.withLock { $0.taken } }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        let price = try JSONDecoder().decode(SubscriptionPriceCreateRequest.self, from: request.body ?? Data())
        state.withLock { $0.sent.append(price) }
        if let day = price.data.attributes.startDate, day < earliest {
            throw AppStoreConnectError.rejected(
                statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.INVALID", detail: "Invalid startDate=\(day), must be on or after \(earliest)"
            )
        }
        if price.data.attributes.startDate == nil, approved.contains(price.data.relationships.subscription.data.id) {
            throw AppStoreConnectError.rejected(
                statusCode: 409, code: "STATE_ERROR", detail: "Initial price cannot be created again after subscription is approved."
            )
        }
        state.withLock { $0.taken.append(price) }
        return AppStoreConnectResponse(data: Data(#"{"data":{"type":"subscriptionPrices","id":"p1"}}"#.utf8), rateLimit: nil)
    }

    func fetch(_: String) async throws -> AppStoreConnectResponse {
        AppStoreConnectResponse(data: Data("{}".utf8), rateLimit: nil)
    }
}
