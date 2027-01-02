//
//  PriceScheduleAnswers.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// App Store Connect's answers about one price schedule, for a push that
/// reads it before sending the new one.
enum PriceScheduleAnswers {
    static let scheduleID = "sched1"

    static func remote(_ owner: PriceScheduleOwner, base: String = "USA", _ prices: [ManualPrice]) -> [String: Data] {
        let schedule: [String: Any] = ["data": [
            "type": "priceSchedules", "id": scheduleID,
            "relationships": ["baseTerritory": ["data": ["type": "territories", "id": base]]],
        ]]
        return [
            owner.schedulePath: data(schedule),
            owner.manualPricesPath(scheduleID: scheduleID): data(["data": prices.map { resource($0, owner: owner) }]),
        ]
    }

    private static func resource(_ price: ManualPrice, owner: PriceScheduleOwner) -> [String: Any] {
        let point = if case .app = owner { "appPricePoint" } else { "inAppPurchasePricePoint" }
        return [
            "type": "prices", "id": "\(price.territoryID)-\(price.startDay ?? "now")",
            "attributes": ["startDate": price.startDay ?? NSNull(), "endDate": price.endDay ?? NSNull(), "manual": true] as [String: Any],
            "relationships": [
                "territory": ["data": ["type": "territories", "id": price.territoryID]],
                point: ["data": ["type": "pricePoints", "id": price.pricePointID]],
            ],
        ]
    }

    static func data(_ object: [String: Any]) -> Data {
        (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    }
}
