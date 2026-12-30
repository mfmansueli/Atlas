//
//  WaysToPayTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// Answers how people pay a subscription the way App Store Connect does: a
/// monthly price needs its country offered first, an approved
/// subscription's yearly price needs a day, and a country keeps one later
/// price per way to pay.
final class WaysToPayTransport: PushTransport {
    private struct State {
        /// "OFFER DEU,GBR", "POST DEU-39.99 2026-12-30", "DELETE next-USA".
        var log: [String] = []
        /// Where monthly payments are offered; nil when never set up.
        var offered: [String]?
        /// The later price of each country, by way to pay ("MONTHLY.DEU").
        var scheduled: [String: String]
        var taken: [SubscriptionPriceCreateRequest] = []
        var refusedPoints: Set<String>
        var fetched: [String] = []
    }

    static let availabilityID = "av2"
    static let earliest = "2026-12-30"

    /// The price in effect of each country, "month-DEU", by way to pay.
    private let current: [SubscriptionPlanType: [String: String]]
    /// The first write is made, and its answer lost.
    private let losesFirstAnswer: Bool
    private let state: Mutex<State>

    init(
        offered: [String]? = nil, scheduled: [String: String] = [:], refusedPoints: Set<String> = [],
        current: [SubscriptionPlanType: [String: String]] = [:], losesFirstAnswer: Bool = false
    ) {
        self.current = current
        self.losesFirstAnswer = losesFirstAnswer
        state = Mutex(State(offered: offered, scheduled: scheduled, refusedPoints: refusedPoints))
    }

    var log: [String] { state.withLock { $0.log } }
    var offered: [String]? { state.withLock { $0.offered } }
    /// What Apple accepted, in order.
    var taken: [SubscriptionPriceCreateRequest] { state.withLock { $0.taken } }
    var fetched: [String] { state.withLock { $0.fetched } }

    /// Apple takes every price from now on.
    func acceptEverything() { state.withLock { $0.refusedPoints = [] } }

    // MARK: - Writes

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        if request.method == .delete { return try delete(request) }
        if request.path.hasPrefix(SubscriptionPlanAvailability.path) { return try offer(request) }
        return try price(JSONDecoder().decode(SubscriptionPriceCreateRequest.self, from: request.body ?? Data()))
    }

    private func offer(_ request: PushRequest) throws -> AppStoreConnectResponse {
        let data = PushPagedRead.body(of: request)?["data"] as? [String: Any]
        let relationships = data?["relationships"] as? [String: Any]
        let territories = (relationships?["availableTerritories"] as? [String: Any])?["data"] as? [[String: Any]] ?? []
        let ids = territories.compactMap { $0["id"] as? String }
        let isNew = request.method == .post
        try state.withLock {
            $0.log.append("\(isNew ? "OFFER" : "UPDATE") \(ids.joined(separator: ","))")
            guard !isNew || $0.offered == nil else {
                throw AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: "The plan has an availability already.")
            }
            $0.offered = ids
        }
        if isNew, losesFirstAnswer { throw AppStoreConnectError.server(statusCode: 504, code: nil, detail: nil) }
        return Self.answer(#"{"data":{"type":"subscriptionPlanAvailabilities","id":"\#(Self.availabilityID)"}}"#)
    }

    private func price(_ price: SubscriptionPriceCreateRequest) throws -> AppStoreConnectResponse {
        let place = "\(price.plan.rawValue).\(price.territoryID)"
        let id = "made-\(price.pricePointID)"
        try state.withLock {
            $0.log.append("POST \(price.pricePointID) \(price.startDay ?? "undated")")
            if price.plan == .monthly, $0.offered?.contains(price.territoryID) != true {
                throw AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: "The plan isn't available in the territory.")
            }
            if price.startDay == nil, price.plan == .upfront {
                throw AppStoreConnectError.rejected(
                    statusCode: 409, code: "STATE_ERROR", detail: "Initial price cannot be created again after subscription is approved."
                )
            }
            let points = [price.pricePointID] + (price.included ?? []).map(\.relationships.subscriptionPricePoint.data.id)
            if !$0.refusedPoints.isDisjoint(with: points) {
                throw AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: "The price point can't be used.")
            }
            if price.startDay != nil {
                guard $0.scheduled[place] == nil else { throw PriceStartTransport.oneAtATime }
                $0.scheduled[place] = id
            }
            $0.taken.append(price)
        }
        return Self.answer(#"{"data":{"type":"subscriptionPrices","id":"\#(id)"}}"#)
    }

    private func delete(_ request: PushRequest) throws -> AppStoreConnectResponse {
        let id = request.path.split(separator: "/").last.map(String.init) ?? ""
        try state.withLock {
            $0.log.append("DELETE \(id)")
            guard let place = $0.scheduled.first(where: { $0.value == id })?.key else { throw AppStoreConnectError.notFound(detail: nil) }
            $0.scheduled[place] = nil
        }
        return Self.answer("")
    }

    // MARK: - Reads

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        let (offered, scheduled) = state.withLock {
            $0.fetched.append(path)
            return ($0.offered, $0.scheduled)
        }
        if path.contains("/planAvailabilities") { return Self.answer(Self.plans(hasMonthly: offered != nil)) }
        if path.contains("/availableTerritories") {
            return Self.list((offered ?? []).map { #"{"type":"territories","id":"\#($0)"}"# })
        }
        guard path.contains("/prices?") else { return Self.answer("{}") }
        let plan: SubscriptionPlanType = path.contains(SubscriptionPlanType.monthly.rawValue) ? .monthly : .upfront
        let now = (current[plan] ?? [:]).map { Self.price($0.value, in: $0.key, plan: plan, start: nil) }
        let later = scheduled.filter { $0.key.hasPrefix(plan.rawValue) }.map { entry in
            Self.price(entry.value, in: String(entry.key.dropFirst(plan.rawValue.count + 1)), plan: plan, start: "2027-02-01")
        }
        return Self.list(now + later)
    }

    private static func plans(hasMonthly: Bool) -> String {
        let monthly = #",{"type":"subscriptionPlanAvailabilities","id":"\#(availabilityID)","attributes":{"planType":"MONTHLY"}}"#
        return #"{"data":[{"type":"subscriptionPlanAvailabilities","id":"av1","attributes":{"planType":"UPFRONT"}}\#(hasMonthly ? monthly : "")]}"#
    }

    private static func price(_ id: String, in territoryID: String, plan: SubscriptionPlanType, start: String?) -> String {
        let day = start.map { "\"\($0)\"" } ?? "null"
        return """
        {"type":"subscriptionPrices","id":"\(id)","attributes":{"startDate":\(day),"preserved":false,"planType":"\(plan.rawValue)"},
         "relationships":{"territory":{"data":{"type":"territories","id":"\(territoryID)"}}}}
        """
    }

    private static func list(_ resources: [String]) -> AppStoreConnectResponse {
        answer(#"{"data":[\#(resources.joined(separator: ","))]}"#)
    }

    private static func answer(_ json: String) -> AppStoreConnectResponse {
        AppStoreConnectResponse(data: Data(json.utf8), rateLimit: nil)
    }
}
