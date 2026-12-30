//
//  PromotedPurchaseRemoval.swift
//  Atlas
//

import Foundation

/// Stop Promoting…: `DELETE /v1/promotedPurchases/{id}`. One that's gone
/// already counts as done.
struct PromotedPurchaseRemoval: Hashable, Sendable {
    var promotionID: String

    init(promotionID: String) {
        self.promotionID = promotionID
    }

    init?(_ request: PushRequest) {
        let prefix = PromotedPurchaseCreate.path + "/"
        guard request.method == .delete, request.path.hasPrefix(prefix) else { return nil }
        self.init(promotionID: String(request.path.dropFirst(prefix.count)))
    }

    var request: PushRequest {
        PushRequest(method: .delete, path: "\(PromotedPurchaseCreate.path)/\(promotionID)", body: nil)
    }

    @MainActor
    func send(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void = { _ in }) async throws {
        do {
            try await note(transport.send(request).rateLimit)
        } catch AppStoreConnectError.notFound {
            // Already gone.
        }
    }
}
