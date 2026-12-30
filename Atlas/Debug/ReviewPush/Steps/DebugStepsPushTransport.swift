//
//  DebugStepsPushTransport.swift
//  Atlas
//

#if DEBUG
import Foundation
import Synchronization

/// Simulates App Store Connect for the `push-steps` scenes: it sells in
/// every territory of Atlas's table, equalizes one price in all of them and
/// keeps which countries of each subscription got their price and offer. Batched writes can
/// be refused, and so can one country at a time. Approved subscriptions
/// refuse a price with no start day, and answer with both hourly counts.
final class DebugStepsPushTransport: PushTransport {
    private struct State {
        /// By subscription.
        var priced: [String: Set<String>] = [:]
        var offered: [String: Set<String>] = [:]
        var used = 441
    }

    static let price = "4.99"

    private let state = Mutex(State())
    private let delay: Duration
    private let refusesBatches: Bool
    private let refused: Set<String>
    private let isApproved: Bool
    private let territories = TerritoryCatalog.standard.territories.map(\.id)

    init(delay: Duration, refusesBatches: Bool = false, refused: Set<String> = [], isApproved: Bool = false) {
        self.delay = delay
        self.refusesBatches = refusesBatches
        self.refused = refused
        self.isApproved = isApproved
    }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        try await Task.sleep(for: delay)
        let body = PushPagedRead.body(of: request) ?? [:]
        if request.method == .patch, let included = body["included"] as? [[String: Any]] {
            if refusesBatches { throw Self.refusal("Inline creates aren’t allowed here.") }
            included.forEach(keep)
        } else if request.method == .post, let resource = body["data"] as? [String: Any] {
            let isOffer = resource["type"] as? String == "subscriptionIntroductoryOffers"
            if isOffer, let country = PushPagedRead.relationshipID("territory", of: resource), refused.contains(country) {
                throw Self.refusal("The offer isn’t available in this territory.")
            }
            if isApproved, let price = SubscriptionPriceCreateRequest(request), price.startDay == nil {
                throw AppStoreConnectError.rejected(
                    statusCode: 409, code: "STATE_ERROR", detail: "Initial price cannot be created again after subscription is approved."
                )
            }
            keep(resource)
        }
        let type = request.path.split(separator: "/").last.map(String.init) ?? "debug"
        let created = #"{"data":{"type":"\#(type)","id":"debug-\#(type)"}}"#
        return response(request.method == .post ? created : "{}")
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        try await Task.sleep(for: delay)
        if path == SubscriptionAvailabilityEverywhere.territoriesPath || path.contains("/availableTerritories") {
            return response(Self.list(territories.map { #"{"id":"\#($0)"}"# }))
        }
        if path.contains("/pricePoints?") {
            return response(Self.list([#"{"id":"p-USA","attributes":{"customerPrice":"\#(Self.price)"}}"#]))
        }
        if path.contains("/equalizations") { return response(Self.list(territories.filter { $0 != "USA" }.map(Self.inTerritory))) }
        // /v1/subscriptions/{id}/…
        let subscription = path.split(separator: "/").dropFirst(2).first.map(String.init) ?? ""
        if path.contains("/prices?") { return response(Self.list(state.withLock { $0.priced[subscription] ?? [] }.map(Self.inTerritory))) }
        if path.contains("/introductoryOffers?") {
            return response(Self.list(state.withLock { $0.offered[subscription] ?? [] }.map(Self.inTerritory)))
        }
        if path.contains("/versions?") {
            return response(Self.list([#"{"id":"v1","attributes":{"version":1,"state":"PREPARE_FOR_SUBMISSION"}}"#]))
        }
        return response(path.contains("/planAvailabilities") ? Self.list([#"{"id":"av1","attributes":{"planType":"UPFRONT"}}"#]) : "{}")
    }

    /// The country a price or an offer was made in.
    private func keep(_ resource: [String: Any]) {
        guard let type = resource["type"] as? String, let country = PushPagedRead.relationshipID("territory", of: resource),
              let subscription = PushPagedRead.relationshipID("subscription", of: resource)
        else { return }
        state.withLock { state in
            if type == "subscriptionPrices" { state.priced[subscription, default: []].insert(country) }
            if type == "subscriptionIntroductoryOffers" { state.offered[subscription, default: []].insert(country) }
        }
    }

    private func response(_ body: String) -> AppStoreConnectResponse {
        let used = state.withLock { state in
            state.used += 1
            return state.used
        }
        let limit = AppStoreConnectRateLimit.defaultHourlyLimit
        if isApproved, used.isMultiple(of: 2) {
            let information = AppStoreConnectRateLimit(limit: limit, remaining: limit - 32, minuteLimit: 150)
            return AppStoreConnectResponse(data: Data(body.utf8), rateLimit: information)
        }
        return AppStoreConnectResponse(data: Data(body.utf8), rateLimit: AppStoreConnectRateLimit(limit: limit, remaining: max(0, limit - used)))
    }

    private static func refusal(_ detail: String) -> AppStoreConnectError {
        .rejected(statusCode: 409, code: "ENTITY_ERROR.RELATIONSHIP.INVALID", detail: detail)
    }

    private static func list(_ items: [String]) -> String {
        #"{"data":[\#(items.joined(separator: ","))]}"#
    }

    private static func inTerritory(_ territory: String) -> String {
        #"{"id":"p-\#(territory)","relationships":{"territory":{"data":{"type":"territories","id":"\#(territory)"}}}}"#
    }
}
#endif
