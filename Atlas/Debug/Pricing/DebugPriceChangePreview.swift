//
//  DebugPriceChangePreview.swift
//  Atlas
//

#if DEBUG
import Foundation

/// App Store Connect's answer to a price change preview in DEBUG scenes:
/// the United States and Mexico, back to its automatic price, go up; every
/// other country goes down.
enum DebugPriceChangePreview {
    /// Nil for any other request.
    static func answer(to request: PushRequest) -> Data? {
        guard request.path == PriceChangePreviewRequest.path,
              let attributes = (PushPagedRead.body(of: request)?["data"] as? [String: Any])?["attributes"] as? [String: Any],
              let changes = attributes["proposedChanges"] as? [[String: Any]]
        else { return nil }
        let results = changes.compactMap { $0["territoryId"] as? String }.map { territoryID in
            let type: PriceChangePreviewType = ["USA", "MEX"].contains(territoryID) ? .increase : .decrease
            return ["territoryId": territoryID, "changeType": type.rawValue]
        }
        return try? JSONSerialization.data(withJSONObject: ["data": ["attributes": ["changeResults": results]]])
    }
}
#endif
