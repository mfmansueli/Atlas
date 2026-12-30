//
//  PromotedOrderWrite.swift
//  Atlas
//

import Foundation

/// The whole order of an app's promoted purchases, one `PATCH
/// /v1/apps/{id}/relationships/promotedPurchases`. The queued request names
/// purchases, not promotions: those just added get their ID in the same
/// push, so each is looked up right before the order goes.
struct PromotedOrderWrite: Hashable, Sendable {
    var appID: StoreApp.ID
    var owners: [PromotedPurchaseOwner]

    private static let prefix = "{promotedPurchase:"

    init(appID: StoreApp.ID, owners: [PromotedPurchaseOwner]) {
        self.appID = appID
        self.owners = owners
    }

    init?(_ request: PushRequest) {
        let path = request.path.split(separator: "/").map(String.init)
        guard request.method == .patch, path.count == 5, path[1] == "apps", path[4] == PromotedPurchaseCreate.type,
              let items = PromotedRequestBody.object(request)?["data"] as? [[String: Any]]
        else { return nil }
        let owners = items.compactMap { item -> PromotedPurchaseOwner? in
            guard let id = item["id"] as? String, id.hasPrefix(Self.prefix), id.hasSuffix("}") else { return nil }
            return PromotedPurchaseOwner(key: String(id.dropFirst(Self.prefix.count).dropLast()))
        }
        guard owners.count == items.count else { return nil }
        self.init(appID: path[2], owners: owners)
    }

    var request: PushRequest {
        Self.request(appID: appID, ids: owners.map { "\(Self.prefix)\($0.key)}" })
    }

    static func request(appID: StoreApp.ID, ids: [String]) -> PushRequest {
        PromotedRequestBody.request(.patch, PromotedPurchasesLoader.orderPath(appID: appID), [
            "data": ids.map { ["type": PromotedPurchaseCreate.type, "id": $0] },
        ])
    }

    /// The promotions' IDs in this order. One App Store Connect has and the
    /// order doesn't name (made since, or turned off) keeps its place at
    /// the end; one it no longer has is left out.
    func ids(among promotions: [PromotedPurchase]) -> [String] {
        let named = owners.compactMap { owner in promotions.first { $0.owner == owner }?.id }
        return named + promotions.map(\.id).filter { !named.contains($0) }
    }

    /// Sends it, unless App Store Connect has this order already.
    /// `isWaiting` says whether a purchase's own change is still in the
    /// queue: an order without it would be wrong, so it waits too.
    @MainActor
    func send(
        via transport: any PushTransport, isWaiting: (PromotedPurchaseOwner) -> Bool, note: (AppStoreConnectRateLimit?) -> Void = { _ in }
    ) async throws {
        let promotions = try await PromotedPurchasesLoader(transport: transport).promotions(appID: appID, note: note)
        let missing = owners.filter { owner in !promotions.contains { $0.owner == owner } }
        guard !missing.contains(where: isWaiting) else { throw PromotedPushError.orderNeedsAdditions }
        let ids = ids(among: promotions)
        guard ids != promotions.map(\.id), !ids.isEmpty else { return }
        try await note(transport.send(Self.request(appID: appID, ids: ids)).rateLimit)
    }
}
