//
//  IntroductoryOffersTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// App Store Connect for one subscription's introductory offers, sold in
/// `territories` countries (`T001`, …), some with an offer already. The
/// batched `PATCH` can be refused at its `n`th time, take the place of
/// the offers there (`replaces`) or show late in a read; one country's own
/// write can be refused.
final class IntroductoryOffersTransport: PushTransport {
    private struct State {
        var sent: [PushRequest] = []
        var offered: [String]
        var patches = 0
        var lateReads: Int
        var inFlight = 0
        var mostInFlight = 0
    }

    static let subscriptionID = "sub1"
    static let refusal = AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR.INCLUDED.INVALID", detail: "Not allowed.")

    private let state: Mutex<State>
    private let territories: [String]
    private let refused: Set<String>
    private let postFailure: (any Error)?
    private let patchFailure: (any Error)?
    private let failingPatch: Int
    private let replaces: Bool

    init(
        territories: Int = 175, offered: [String] = [], refused: Set<String> = [], postFailure: (any Error)? = nil,
        patchFailure: (any Error)? = nil, failingPatch: Int = 1, replaces: Bool = false, lateReads: Int = 0
    ) {
        self.territories = (1..<(territories + 1)).map(StartingPricesTransport.territory)
        self.refused = refused
        self.postFailure = postFailure
        self.patchFailure = patchFailure
        self.failingPatch = failingPatch
        self.replaces = replaces
        state = Mutex(State(offered: offered, lateReads: lateReads))
    }

    var sent: [PushRequest] { state.withLock { $0.sent } }
    var offered: Set<String> { state.withLock { Set($0.offered) } }
    var mostInFlight: Int { state.withLock { $0.mostInFlight } }
    var patches: [PushRequest] { sent.filter { $0.method == .patch } }
    var posts: [PushRequest] { sent.filter { $0.method == .post } }

    static func included(_ request: PushRequest) -> [[String: Any]] {
        PushPagedRead.body(of: request)?["included"] as? [[String: Any]] ?? []
    }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        let patch = state.withLock { state in
            state.sent.append(request)
            state.inFlight += 1
            state.mostInFlight = max(state.mostInFlight, state.inFlight)
            if request.method == .patch { state.patches += 1 }
            return state.patches
        }
        try? await Task.sleep(for: .milliseconds(3))
        state.withLock { $0.inFlight -= 1 }
        switch request.method {
        case .patch:
            if patch == failingPatch, let patchFailure { throw patchFailure }
            let made = Self.included(request).compactMap { PushPagedRead.relationshipID("territory", of: $0) }
            state.withLock { $0.offered = replaces ? made : $0.offered + made }
        case .delete:
            // The offers' IDs are "o-<territory>".
            let country = String(request.path.split(separator: "/").last?.dropFirst(2) ?? "")
            if refused.contains(country) { throw Self.refusal }
            state.withLock { $0.offered.removeAll { $0 == country } }
        default:
            let data = PushPagedRead.body(of: request)?["data"] as? [String: Any] ?? [:]
            guard let country = PushPagedRead.relationshipID("territory", of: data) else { break }
            if let postFailure { throw postFailure }
            if refused.contains(country) { throw Self.refusal }
            state.withLock { $0.offered.append(country) }
        }
        return AppStoreConnectResponse(data: Data(), rateLimit: nil)
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        let body: String
        if path.contains("/planAvailabilities?") {
            body = #"{"data":[{"id":"av1","attributes":{"planType":"UPFRONT","availableInNewTerritories":true}}]}"#
        } else if path == SubscriptionPlanFixtures.territoriesPath("subscriptionPlanAvailabilities", id: "av1") {
            body = #"{"data":[\#(territories.map { #"{"id":"\#($0)"}"# }.joined(separator: ","))]}"#
        } else if path.contains("/introductoryOffers?") {
            let offered = state.withLock { state -> [String] in
                guard state.patches > 0, state.lateReads > 0 else { return state.offered }
                state.lateReads -= 1
                return []
            }
            body = #"{"data":[\#(offered.map(Self.offer).joined(separator: ","))]}"#
        } else {
            body = #"{"data":{"id":"av1"}}"#
        }
        return AppStoreConnectResponse(data: Data(body.utf8), rateLimit: nil)
    }

    private static func offer(_ territory: String) -> String {
        #"{"id":"o-\#(territory)","attributes":{},"relationships":{"territory":{"data":{"type":"territories","id":"\#(territory)"}}}}"#
    }
}
