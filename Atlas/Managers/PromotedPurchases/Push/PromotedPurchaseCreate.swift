//
//  PromotedPurchaseCreate.swift
//  Atlas
//

import Foundation

/// Promotes a purchase: `POST /v1/promotedPurchases`, or turns its
/// promotion back on when App Store Connect kept one. Looks first, so a
/// push that's tried again never promotes it twice.
struct PromotedPurchaseCreate: Hashable, Sendable {
    static let type = "promotedPurchases"
    static let path = "/v1/promotedPurchases"

    var appID: StoreApp.ID
    var owner: PromotedPurchaseOwner

    init(appID: StoreApp.ID, owner: PromotedPurchaseOwner) {
        self.appID = appID
        self.owner = owner
    }

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        guard request.method == .post, request.path == Self.path,
              let data = PromotedRequestBody.object(request)?["data"] as? [String: Any],
              let appID = RetentionJSON.relatedID("app", of: data)
        else { return nil }
        let owner = PromotedPurchaseKind.allCases.lazy.compactMap { kind in
            RetentionJSON.relatedID(kind.promotionRelationship, of: data).map { PromotedPurchaseOwner(kind: kind, id: $0) }
        }.first
        guard let owner else { return nil }
        self.init(appID: appID, owner: owner)
    }

    var request: PushRequest {
        PromotedRequestBody.request(.post, Self.path, [
            "data": [
                "type": Self.type,
                "attributes": ["visibleForAllUsers": true, "enabled": true],
                "relationships": [
                    "app": PromotedRequestBody.reference("apps", appID),
                    owner.kind.promotionRelationship: PromotedRequestBody.reference(owner.kind.ownerType, owner.id),
                ],
            ],
        ])
    }

    static func turnOn(id: String) -> PushRequest {
        PromotedRequestBody.request(.patch, "\(path)/\(id)", ["data": ["type": type, "id": id, "attributes": ["enabled": true]]])
    }

    /// Returns the promotion's ID.
    @MainActor
    func send(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void = { _ in }) async throws -> String {
        if let existing = try await existing(via: transport, note: note) {
            if !existing.isEnabled { try await note(transport.send(Self.turnOn(id: existing.id)).rateLimit) }
            return existing.id
        }
        let response = try await transport.send(request)
        note(response.rateLimit)
        guard let id = RetentionJSON.resource(in: response.data)?.id else { throw AppStoreConnectError.unexpectedPayload }
        return id
    }

    /// The purchase's promotion now, if it has one.
    @MainActor
    private func existing(
        via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> (id: String, isEnabled: Bool)? {
        let response: AppStoreConnectResponse
        do {
            response = try await transport.fetch(owner.promotionPath)
        } catch AppStoreConnectError.notFound {
            return nil
        }
        note(response.rateLimit)
        guard let resource = RetentionJSON.object(response.data)?["data"] as? [String: Any], let id = resource["id"] as? String else { return nil }
        return (id, RetentionJSON.attributes(of: resource)["enabled"] as? Bool ?? true)
    }
}
