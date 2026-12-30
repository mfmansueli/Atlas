//
//  PromotedPurchasesLoader.swift
//  Atlas
//

import Foundation

/// Reads an app's promoted purchases from App Store Connect: the
/// promotions with the purchase each shows, their order, and each
/// purchase's versions, since the picture and its review belong to those.
struct PromotedPurchasesLoader: Sendable {
    let transport: any PushTransport

    @MainActor
    func content(appID: StoreApp.ID, note: (AppStoreConnectRateLimit?) -> Void = { _ in }) async throws -> PromotedPurchasesContent {
        let all = try await promotions(appID: appID, note: note)
        let shown = all.filter(\.isEnabled)
        let versions = try await versions(of: shown.map(\.owner))
        return PromotedPurchasesContent(promotions: shown, disabled: all.filter { !$0.isEnabled }, versions: versions)
    }

    /// Every promotion, turned off ones too, in the order people see them.
    @MainActor
    func promotions(appID: StoreApp.ID, note: (AppStoreConnectRateLimit?) -> Void = { _ in }) async throws -> [PromotedPurchase] {
        let document = try await RetentionJSON.resources(at: Self.promotionsPath(appID: appID), via: transport, note: note)
        let promotions = Self.promotions(in: document)
        guard promotions.count > 1 else { return promotions }
        // The list's own order isn't documented; the relationship's is what
        // App Store Connect lets an app reorder.
        let order = try await RetentionJSON.resources(at: Self.orderPath(appID: appID) + "?limit=200", via: transport, note: note)
        return Self.sorted(promotions, by: order.data.compactMap { $0["id"] as? String })
    }

    /// The versions of each purchase, by `PromotedPurchaseOwner.key`.
    @MainActor
    func versions(of owners: [PromotedPurchaseOwner]) async throws -> [String: [PurchaseVersion]] {
        let lists = try await ConcurrentReads.map(owners) { owner in try await versions(of: owner) }
        return Dictionary(zip(owners.map(\.key), lists)) { first, _ in first }
    }

    @MainActor
    func versions(of owner: PromotedPurchaseOwner) async throws -> [PurchaseVersion] {
        do {
            return try await Self.versions(in: RetentionJSON.resources(at: owner.versionsPath, via: transport), kind: owner.kind)
        } catch AppStoreConnectError.notFound {
            return []
        }
    }

    // MARK: - Paths

    static func promotionsPath(appID: StoreApp.ID) -> String {
        "/v1/apps/\(appID)/promotedPurchases?include=inAppPurchaseV2,subscription&limit=200"
    }

    static func orderPath(appID: StoreApp.ID) -> String {
        "/v1/apps/\(appID)/relationships/promotedPurchases"
    }

    // MARK: - Reading

    static func promotions(in document: (data: [[String: Any]], included: [[String: Any]])) -> [PromotedPurchase] {
        let names = Dictionary(document.included.compactMap { resource -> (String, String)? in
            guard let type = resource["type"] as? String, let id = resource["id"] as? String,
                  let name = RetentionJSON.string("name", of: resource) else { return nil }
            return ("\(type)/\(id)", name)
        }) { first, _ in first }
        return document.data.compactMap { resource in
            guard let id = resource["id"] as? String else { return nil }
            let owner = PromotedPurchaseKind.allCases.lazy.compactMap { kind in
                RetentionJSON.relatedID(kind.promotionRelationship, of: resource).map { PromotedPurchaseOwner(kind: kind, id: $0) }
            }.first
            guard let owner else { return nil }
            let attributes = RetentionJSON.attributes(of: resource)
            return PromotedPurchase(
                id: id,
                owner: owner,
                name: names[owner.key],
                review: (attributes["state"] as? String).flatMap(PromotedPurchase.Review.init(rawValue:)),
                isEnabled: attributes["enabled"] as? Bool ?? true,
                isVisibleForAllUsers: attributes["visibleForAllUsers"] as? Bool ?? true
            )
        }
    }

    /// `promotions` as `ids` orders them; one it doesn't name goes last.
    static func sorted(_ promotions: [PromotedPurchase], by ids: [String]) -> [PromotedPurchase] {
        let rank = Dictionary(zip(ids, ids.indices)) { first, _ in first }
        return promotions.enumerated().sorted { first, second in
            let left = rank[first.element.id] ?? .max
            let right = rank[second.element.id] ?? .max
            return left == right ? first.offset < second.offset : left < right
        }.map(\.element)
    }

    static func versions(in document: (data: [[String: Any]], included: [[String: Any]]), kind: PromotedPurchaseKind) -> [PurchaseVersion] {
        var pictures: [String: PurchasePicture] = [:]
        var texts: [String: (locale: String, text: PurchaseVersion.Text)] = [:]
        for resource in document.included {
            guard let id = resource["id"] as? String else { continue }
            if resource["type"] as? String == kind.imageType {
                pictures[id] = picture(resource, id: id)
            } else if let locale = RetentionJSON.string("locale", of: resource) {
                let text = PurchaseVersion.Text(
                    name: RetentionJSON.string("name", of: resource) ?? "", detail: RetentionJSON.string("description", of: resource) ?? ""
                )
                texts[id] = (locale, text)
            }
        }
        return document.data.compactMap { resource in
            guard let id = resource["id"] as? String else { return nil }
            // The version's one picture first, then the rest it lists.
            var pictureIDs = [RetentionJSON.relatedID("image", of: resource)].compactMap(\.self)
            pictureIDs += RetentionJSON.relatedIDs("images", of: resource).filter { !pictureIDs.contains($0) }
            let localized = RetentionJSON.relatedIDs("localizations", of: resource).compactMap { texts[$0] }
            return PurchaseVersion(
                id: id,
                number: RetentionJSON.int("version", of: resource) ?? 0,
                state: RetentionJSON.string("state", of: resource),
                pictures: pictureIDs.compactMap { pictures[$0] },
                texts: Dictionary(localized.map { ($0.locale, $0.text) }) { first, _ in first }
            )
        }
    }

    private static func picture(_ resource: [String: Any], id: String) -> PurchasePicture {
        let attributes = RetentionJSON.attributes(of: resource)
        return PurchasePicture(
            id: id,
            fileName: attributes["fileName"] as? String,
            byteCount: RetentionJSON.int("fileSize", of: resource),
            assetToken: attributes["assetToken"] as? String,
            templateURL: (attributes["imageAsset"] as? [String: Any])?["templateUrl"] as? String,
            delivery: (attributes["assetDeliveryState"] as? [String: Any])?["state"] as? String
        )
    }
}
