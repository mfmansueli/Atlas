//
//  PriceStartTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// Answers subscription prices the way App Store Connect does: an approved
/// subscription's price needs a start day, no earlier than `earliest`, and
/// a territory takes one scheduled price at a time, which goes only before
/// it starts.
final class PriceStartTransport: PushTransport {
    private struct State {
        /// "POST new-BRA 2026-12-30", "DELETE s1", in order.
        var log: [String] = []
        var sent: [SubscriptionPriceCreateRequest] = []
        var taken: [SubscriptionPriceCreateRequest] = []
        /// The scheduled price each territory has, by subscription and territory.
        var scheduled: [String: String] = [:]
    }

    private let approved: Set<String>
    private let earliest: String
    /// Price points Apple says no to.
    private let refusedPoints: Set<String>
    /// Price IDs whose delete is refused, and how.
    private let refusedDeletes: [String: AppStoreConnectError]
    /// Whether `planType` is a word Apple doesn't take here.
    private let refusesPlan: Bool
    /// What every read answers.
    private let prices: Data
    private let state: Mutex<State>

    init(
        approved: Set<String>, earliest: String, scheduled: [String: String] = [:], refusedPoints: Set<String> = [],
        refusedDeletes: [String: AppStoreConnectError] = [:], refusesPlan: Bool = false, prices: Data = Data("{}".utf8)
    ) {
        self.approved = approved
        self.earliest = earliest
        self.refusedPoints = refusedPoints
        self.refusedDeletes = refusedDeletes
        self.refusesPlan = refusesPlan
        self.prices = prices
        state = Mutex(State(scheduled: scheduled))
    }

    var sent: [SubscriptionPriceCreateRequest] { state.withLock { $0.sent } }
    /// What Apple accepted.
    var taken: [SubscriptionPriceCreateRequest] { state.withLock { $0.taken } }
    var log: [String] { state.withLock { $0.log } }

    static let oneAtATime = AppStoreConnectError.rejected(
        statusCode: 409, code: "ENTITY_ERROR", detail: "The territory already has a scheduled price."
    )

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        if request.method == .delete { return try delete(request) }
        let price = try JSONDecoder().decode(SubscriptionPriceCreateRequest.self, from: request.body ?? Data())
        let day = price.startDay
        state.withLock {
            $0.sent.append(price)
            $0.log.append("POST \(price.pricePointID) \(day ?? "undated")")
        }
        if refusesPlan, price.data.attributes.planType != nil {
            throw AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.UNKNOWN", detail: "'planType' isn't an attribute here.")
        }
        if let day, day < earliest {
            throw AppStoreConnectError.rejected(
                statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.INVALID", detail: "Invalid startDate=\(day), must be on or after \(earliest)"
            )
        }
        if day == nil, approved.contains(price.subscriptionID) {
            throw AppStoreConnectError.rejected(
                statusCode: 409, code: "STATE_ERROR", detail: "Initial price cannot be created again after subscription is approved."
            )
        }
        if refusedPoints.contains(price.pricePointID) {
            throw AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: "The price point can't be used.")
        }
        let id = "made-\(price.pricePointID)"
        let place = "\(price.subscriptionID).\(price.territoryID)"
        try state.withLock {
            if day != nil {
                guard $0.scheduled[place] == nil else { throw Self.oneAtATime }
                $0.scheduled[place] = id
            }
            $0.taken.append(price)
        }
        return AppStoreConnectResponse(data: Data(#"{"data":{"type":"subscriptionPrices","id":"\#(id)"}}"#.utf8), rateLimit: nil)
    }

    func fetch(_: String) async throws -> AppStoreConnectResponse {
        AppStoreConnectResponse(data: prices, rateLimit: nil)
    }

    private func delete(_ request: PushRequest) throws -> AppStoreConnectResponse {
        let id = request.path.split(separator: "/").last.map(String.init) ?? ""
        state.withLock { $0.log.append("DELETE \(id)\(request.body == nil ? "" : " with a body")") }
        if let refusal = refusedDeletes[id] { throw refusal }
        try state.withLock {
            guard let place = $0.scheduled.first(where: { $0.value == id })?.key else { throw AppStoreConnectError.notFound(detail: nil) }
            $0.scheduled[place] = nil
        }
        return AppStoreConnectResponse(data: Data(), rateLimit: nil)
    }
}
