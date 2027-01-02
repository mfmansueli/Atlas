//
//  PriceScheduleBody.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A price schedule's body as App Store Connect would read it, one line per
/// inline price: "USA p1 now → 2027-02-01", "USA p2 2027-02-01 → open".
struct PriceScheduleBody {
    let object: [String: Any]

    init(_ request: PushRequest?) throws {
        let body = try #require(request?.body)
        object = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
    }

    private var relationships: [String: Any] {
        ((object["data"] as? [String: Any])?["relationships"] as? [String: Any]) ?? [:]
    }

    private var included: [[String: Any]] { object["included"] as? [[String: Any]] ?? [] }

    var baseTerritoryID: String? { Self.id(relationships["baseTerritory"]) }

    /// The app's or the in-app purchase's ID.
    var ownerID: String? { Self.id(relationships["app"]) ?? Self.id(relationships["inAppPurchase"]) }

    /// The local IDs `manualPrices` names, which `included` has to hold.
    var listedIDs: [String] {
        ((relationships["manualPrices"] as? [String: Any])?["data"] as? [[String: Any]] ?? []).compactMap { $0["id"] as? String }
    }

    var includedIDs: [String] { included.compactMap { $0["id"] as? String } }

    /// Whether every inline price says both days, `null` included.
    var saysEveryDay: Bool {
        included.allSatisfy { price in
            let attributes = price["attributes"] as? [String: Any]
            return ["startDate", "endDate"].allSatisfy { attributes?[$0] is String || attributes?[$0] is NSNull }
        }
    }

    /// The in-app purchase each inline price belongs to.
    var purchaseIDs: Set<String> {
        Set(included.compactMap { Self.id(($0["relationships"] as? [String: Any])?["inAppPurchaseV2"]) })
    }

    var lines: [String] {
        included.map { price in
            let relationships = price["relationships"] as? [String: Any]
            let point = Self.id(relationships?["appPricePoint"]) ?? Self.id(relationships?["inAppPurchasePricePoint"]) ?? "?"
            let attributes = price["attributes"] as? [String: Any]
            let territory = (price["id"] as? String ?? "").dropFirst("${price-".count).prefix(3)
            return "\(territory) \(point) \(attributes?["startDate"] as? String ?? "now") → \(attributes?["endDate"] as? String ?? "open")"
        }
    }

    private static func id(_ relationship: Any?) -> String? {
        ((relationship as? [String: Any])?["data"] as? [String: Any])?["id"] as? String
    }
}
