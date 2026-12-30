//
//  InAppPurchaseAvailabilityReader.swift
//  Atlas
//

import Foundation

/// Reads where an in-app purchase is sold: its availability, then that
/// availability's territories.
struct InAppPurchaseAvailabilityReader: Hashable, Sendable {
    var purchaseID: String

    struct Availability: Hashable, Sendable {
        var availableInNewTerritories: Bool?
        var territoryIDs: [String]
    }

    /// `GET` its availability.
    var path: String {
        "/v2/inAppPurchases/\(purchaseID)/inAppPurchaseAvailability?fields%5BinAppPurchaseAvailabilities%5D=availableInNewTerritories"
    }

    /// `GET` an availability's territories.
    static func territoriesPath(availabilityID: String) -> String {
        "/v1/inAppPurchaseAvailabilities/\(availabilityID)/availableTerritories?fields%5Bterritories%5D=currency&limit=200"
    }

    /// Nil when it has none yet: it's sold nowhere.
    @MainActor
    func availability(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws -> Availability? {
        let response: AppStoreConnectResponse
        do {
            response = try await transport.fetch(path)
        } catch AppStoreConnectError.notFound {
            return nil
        }
        note(response.rateLimit)
        let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
        guard let data = object?["data"] as? [String: Any], let id = data["id"] as? String else { return nil }
        let territories = try await PushPagedRead.resources(at: Self.territoriesPath(availabilityID: id), via: transport, note: note).data
        return Availability(
            availableInNewTerritories: (data["attributes"] as? [String: Any])?["availableInNewTerritories"] as? Bool,
            territoryIDs: territories.compactMap { $0["id"] as? String }
        )
    }
}
