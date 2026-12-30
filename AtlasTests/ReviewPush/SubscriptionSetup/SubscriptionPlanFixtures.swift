//
//  SubscriptionPlanFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Where a subscription is sold, as App Store Connect answers the reads of
/// `SubscriptionAvailabilityReader`.
enum SubscriptionPlanFixtures {
    /// The plan paid up front, sold in `territories`.
    static func remote(subscriptionID: String, territories: [String], inNewTerritories: Bool = true) -> [String: Data] {
        plans([("av1", "UPFRONT", territories)], subscriptionID: subscriptionID, inNewTerritories: inNewTerritories)
    }

    /// Several plans, each its ID, type and territories.
    static func plans(
        _ plans: [(id: String, type: String, territories: [String])], subscriptionID: String, inNewTerritories: Bool = true
    ) -> [String: Data] {
        let reader = SubscriptionAvailabilityReader(subscriptionID: subscriptionID)
        let list = plans.map {
            #"{"id":"\#($0.id)","attributes":{"planType":"\#($0.type)","availableInNewTerritories":\#(inNewTerritories)}}"#
        }
        var remote = [reader.plansPath: Data(#"{"data":[\#(list.joined(separator: ","))]}"#.utf8)]
        for plan in plans {
            remote[territoriesPath("subscriptionPlanAvailabilities", id: plan.id)] = territories(plan.territories)
        }
        return remote
    }

    /// One App Store Connect lists no plans for: the deprecated resource.
    static func deprecatedRemote(subscriptionID: String, territories ids: [String]) -> [String: Data] {
        let reader = SubscriptionAvailabilityReader(subscriptionID: subscriptionID)
        return [
            reader.plansPath: Data(#"{"data":[]}"#.utf8),
            reader.deprecatedPath: Data(#"{"data":{"id":"old1","attributes":{"availableInNewTerritories":false}}}"#.utf8),
            territoriesPath("subscriptionAvailabilities", id: "old1"): territories(ids),
        ]
    }

    static func territoriesPath(_ resource: String, id: String) -> String {
        "/v1/\(resource)/\(id)/availableTerritories?fields%5Bterritories%5D=currency&limit=200"
    }

    private static func territories(_ ids: [String]) -> Data {
        Data(#"{"data":[\#(ids.map { #"{"id":"\#($0)"}"# }.joined(separator: ","))]}"#.utf8)
    }
}
