//
//  PriceScheduleOwner.swift
//  Atlas
//

import Foundation

/// Whose price schedule it is, and how App Store Connect names its parts:
/// the app's (`POST /v1/appPriceSchedules`) or an in-app purchase's (`POST
/// /v1/inAppPurchasePriceSchedules`). Both take the base territory and every
/// manual price created inline, with its price point and its start and end
/// days (OpenAPI 4.6.1: `AppPriceScheduleCreateRequest`,
/// `InAppPurchasePriceScheduleCreateRequest`).
enum PriceScheduleOwner: Hashable, Sendable {
    case app(String)
    case inAppPurchase(String)

    static let appPath = "/v1/appPriceSchedules"
    static let inAppPurchasePath = "/v1/inAppPurchasePriceSchedules"
    /// The body's note for the push, never sent.
    static let noteKey = "atlas"

    var path: String {
        switch self {
        case .app: Self.appPath
        case .inAppPurchase: Self.inAppPurchasePath
        }
    }

    // MARK: - Reading the schedule

    /// The schedule with its base territory.
    var schedulePath: String {
        switch self {
        case let .app(id): "/v1/apps/\(id)/appPriceSchedule?include=baseTerritory"
        case let .inAppPurchase(id): "/v2/inAppPurchases/\(id)/iapPriceSchedule?include=baseTerritory"
        }
    }

    /// Its prices set by hand, each with its country and price point.
    func manualPricesPath(scheduleID: String) -> String {
        "\(path)/\(scheduleID)/manualPrices?include=\(pointRelationship),territory&limit=200"
    }

    /// The prices of an answer; nil when one came without its country or
    /// price point, which a new schedule would drop.
    func manualPrices(in resources: [[String: Any]]) -> [ManualPrice]? {
        var prices: [ManualPrice] = []
        for resource in resources {
            guard let territoryID = PushPagedRead.relationshipID("territory", of: resource),
                  let pointID = PushPagedRead.relationshipID(pointRelationship, of: resource)
            else { return nil }
            let attributes = resource["attributes"] as? [String: Any]
            prices.append(ManualPrice(
                territoryID: territoryID, pricePointID: pointID,
                startDay: attributes?["startDate"] as? String, endDay: attributes?["endDate"] as? String
            ))
        }
        return prices
    }

    /// The schedule a request sends. Apple's inline prices name only their
    /// price point; the country is in the local ID Atlas gives them.
    static func schedule(in request: PushRequest, today: String) -> ManualPriceSchedule? {
        guard [appPath, inAppPurchasePath].contains(request.path), let body = PushPagedRead.body(of: request),
              let base = (body["data"] as? [String: Any]).flatMap({ PushPagedRead.relationshipID("baseTerritory", of: $0) })
        else { return nil }
        let prices = (body["included"] as? [[String: Any]] ?? []).compactMap { resource -> ManualPrice? in
            let point = PushPagedRead.relationshipID("appPricePoint", of: resource) ?? PushPagedRead.relationshipID("inAppPurchasePricePoint", of: resource)
            guard let id = resource["id"] as? String, id.hasPrefix(localPrefix), let point else { return nil }
            let attributes = resource["attributes"] as? [String: Any]
            return ManualPrice(
                territoryID: String(id.dropFirst(localPrefix.count).prefix(3)), pricePointID: point,
                startDay: attributes?["startDate"] as? String, endDay: attributes?["endDate"] as? String
            )
        }
        return ManualPriceSchedule(baseTerritoryID: base, prices: prices, today: today)
    }

    // MARK: - Writing it

    /// The whole schedule. `change` goes along for the push.
    func request(_ schedule: ManualPriceSchedule, change: ManualPriceChange? = nil) -> PushRequest {
        let entries = schedule.prices.map { (Self.localID(of: $0), $0) }
        var body: [String: Any] = [
            "data": [
                "type": scheduleType,
                "relationships": [
                    ownerRelationship: ["data": ownerData],
                    "baseTerritory": ["data": ["type": "territories", "id": schedule.baseTerritoryID]],
                    "manualPrices": ["data": entries.map { ["type": priceType, "id": $0.0] }],
                ],
            ],
            "included": entries.map { included($0.1, localID: $0.0) },
        ]
        if let note = change.flatMap(Self.json) { body[Self.noteKey] = note }
        return PushPagedRead.request(.post, path, body)
    }

    // MARK: - Private

    private static let localPrefix = "${price-"

    /// "${price-USA}", and "${price-USA-2027-02-01}" for a later one there.
    private static func localID(of price: ManualPrice) -> String {
        localPrefix + [price.territoryID, price.startDay].compactMap(\.self).joined(separator: "-") + "}"
    }

    private func included(_ price: ManualPrice, localID: String) -> [String: Any] {
        var relationships: [String: Any] = [pointRelationship: ["data": ["type": pointType, "id": price.pricePointID]]]
        if case .inAppPurchase = self { relationships["inAppPurchaseV2"] = ["data": ownerData] }
        return [
            "type": priceType,
            "id": localID,
            "attributes": ["startDate": price.startDay ?? NSNull(), "endDate": price.endDay ?? NSNull()] as [String: Any],
            "relationships": relationships,
        ]
    }

    private static func json(_ change: ManualPriceChange) -> Any? {
        (try? JSONEncoder().encode(change)).flatMap { try? JSONSerialization.jsonObject(with: $0) }
    }

    private var ownerData: [String: String] {
        switch self {
        case let .app(id): ["type": "apps", "id": id]
        case let .inAppPurchase(id): ["type": "inAppPurchases", "id": id]
        }
    }

    private var ownerRelationship: String {
        switch self {
        case .app: "app"
        case .inAppPurchase: "inAppPurchase"
        }
    }

    private var scheduleType: String {
        switch self {
        case .app: "appPriceSchedules"
        case .inAppPurchase: "inAppPurchasePriceSchedules"
        }
    }

    private var priceType: String {
        switch self {
        case .app: "appPrices"
        case .inAppPurchase: "inAppPurchasePrices"
        }
    }

    private var pointRelationship: String {
        switch self {
        case .app: "appPricePoint"
        case .inAppPurchase: "inAppPurchasePricePoint"
        }
    }

    private var pointType: String {
        switch self {
        case .app: "appPricePoints"
        case .inAppPurchase: "inAppPurchasePricePoints"
        }
    }
}
