//
//  PriceChangePreviewRequest.swift
//  Atlas
//

import Foundation

/// `POST /v1/subscriptionPriceChangePreviews`: asks App Store Connect what
/// a subscription's proposed prices do to the people subscribed now. It
/// changes nothing there. Every country goes in one request.
struct PriceChangePreviewRequest: Hashable, Sendable {
    let subscriptionID: String
    let proposals: [PriceChangeProposal]

    static let path = "/v1/subscriptionPriceChangePreviews"
    private static let type = "subscriptionPriceChangePreviews"

    var request: PushRequest {
        let changes = proposals.map(Self.change)
        let data: [String: Any] = [
            "type": Self.type,
            "attributes": ["proposedChanges": changes],
            "relationships": ["subscription": ["data": ["type": "subscriptions", "id": subscriptionID]]],
        ]
        return PushPagedRead.request(.post, Self.path, ["data": data])
    }

    private static func change(_ proposal: PriceChangeProposal) -> [String: Any] {
        var change: [String: Any] = [
            "territoryId": proposal.territoryID, "startDate": proposal.startDay, "basePricePointId": proposal.pricePointID,
        ]
        if !proposal.steps.isEmpty {
            change["additionalPriceTiers"] = proposal.steps.map { ["minQuantity": $0.fromSeats, "subscriptionPricePointId": $0.pricePointID] }
        }
        return change
    }

    /// Territory → what its price does, from App Store Connect's answer.
    static func types(in data: Data) -> [String: PriceChangePreviewType] {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        let attributes = (object?["data"] as? [String: Any])?["attributes"] as? [String: Any]
        let results = attributes?["changeResults"] as? [[String: Any]] ?? []
        var types: [String: PriceChangePreviewType] = [:]
        for result in results {
            guard let territoryID = result["territoryId"] as? String,
                  let type = (result["changeType"] as? String).flatMap(PriceChangePreviewType.init(rawValue:))
            else { continue }
            types[territoryID] = type
        }
        return types
    }
}
