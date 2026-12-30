//
//  PromotedPurchaseChangeBuilder.swift
//  Atlas
//

import Foundation

/// The queue's changes about promoted purchases, "Pricing · Promoted" in
/// Review & Push: one per purchase added, stopped or given another picture,
/// and one for the whole order. Doing the same thing again replaces it.
enum PromotedPurchaseChangeBuilder {
    static let idPrefix = "promoted."

    static var group: String { String(localized: "Pricing · Promoted", comment: "kind:group-title · Review & Push, promoted purchases") }

    /// A purchase as a change names it.
    struct Purchase: Hashable, Sendable {
        var owner: PromotedPurchaseOwner
        var name: String
    }

    /// What a change's row says.
    private struct Words {
        var title: String
        var detail: String
        var before: String
        var after: String
    }

    // MARK: - Names

    static func changeID(_ kind: PromotedPurchaseChangeKind, appID: StoreApp.ID, owner: PromotedPurchaseOwner? = nil) -> PendingChange.ID {
        idPrefix + kind.rawValue + "." + appID + (owner.map { ".\($0.key)" } ?? "")
    }

    static func owns(_ change: PendingChange) -> Bool {
        change.id.hasPrefix(idPrefix)
    }

    static func kind(of change: PendingChange) -> PromotedPurchaseChangeKind? {
        guard owns(change) else { return nil }
        let rest = change.id.dropFirst(idPrefix.count)
        return rest.firstIndex(of: ".").flatMap { PromotedPurchaseChangeKind(rawValue: String(rest[..<$0])) }
    }

    /// The purchase a change adds, stops or gives a picture.
    static func owner(of change: PendingChange) -> PromotedPurchaseOwner? {
        guard let kind = kind(of: change), kind != .order else { return nil }
        let prefix = idPrefix + kind.rawValue + "." + change.appID + "."
        guard change.id.hasPrefix(prefix) else { return nil }
        return PromotedPurchaseOwner(key: String(change.id.dropFirst(prefix.count)))
    }

    /// The picture a change uploads.
    static func picture(in change: PendingChange) -> PromotedPicturePush? {
        change.requests.lazy.compactMap(PromotedPicturePush.init).first
    }

    /// The order a change asks for.
    static func order(in change: PendingChange) -> [PromotedPurchaseOwner]? {
        change.requests.lazy.compactMap(PromotedOrderWrite.init).first?.owners
    }

    // MARK: - Changes

    /// "Add Lumen Plus Annual, with its picture": the picture goes up first,
    /// then the promotion, so a push that stops half way never leaves one
    /// without a picture. `picture` is nil when App Store Connect has one.
    static func add(
        _ purchase: Purchase, picture: PromotedPictureFile?, appID: StoreApp.ID, source: ChangeSource = .you,
        folder: PromotedPictureFolder = .shared
    ) -> PendingChange {
        var requests: [PushRequest] = []
        if let picture { requests.append(upload(picture, owner: purchase.owner, appID: appID, folder: folder).request) }
        requests.append(PromotedPurchaseCreate(appID: appID, owner: purchase.owner).request)
        let title = picture == nil
            ? String(localized: "Add \(purchase.name)", comment: "kind:title · Review & Push, a purchase to promote")
            : String(localized: "Add \(purchase.name), with its picture", comment: "kind:title · Review & Push, a purchase to promote")
        return change(
            .add, purchase: purchase, appID: appID,
            words: Words(
                title: title, detail: pictureDetail(hasPicture: picture != nil, replacesLive: false),
                before: String(localized: "Not promoted", comment: "kind:status"), after: promoted(with: picture)
            ),
            requests: requests, source: source
        )
    }

    /// "New picture for Lumen Plus Annual".
    static func picture(
        _ picture: PromotedPictureFile, for purchase: Purchase, replacesLive: Bool, appID: StoreApp.ID, source: ChangeSource = .you,
        folder: PromotedPictureFolder = .shared
    ) -> PendingChange {
        change(
            .picture, purchase: purchase, appID: appID,
            words: Words(
                title: String(localized: "New picture for \(purchase.name)", comment: "kind:title · Review & Push, a promoted purchase"),
                detail: pictureDetail(hasPicture: true, replacesLive: replacesLive),
                before: String(localized: "The current picture", comment: "kind:status"), after: picture.fileName
            ),
            requests: [upload(picture, owner: purchase.owner, appID: appID, folder: folder).request], source: source
        )
    }

    /// "Stop promoting Lumen Lifetime".
    static func stop(_ purchase: Purchase, promotionID: String, appName: String, appID: StoreApp.ID, source: ChangeSource = .you) -> PendingChange {
        change(
            .stop, purchase: purchase, appID: appID,
            words: Words(
                title: String(localized: "Stop promoting \(purchase.name)", comment: "kind:title · Review & Push, a promoted purchase"),
                detail: stopDetail(appName: appName),
                before: String(localized: "Promoted", comment: "kind:status"), after: String(localized: "Not promoted", comment: "kind:status")
            ),
            requests: [PromotedPurchaseRemoval(promotionID: promotionID).request], source: source
        )
    }

    /// What happens to the picture after the push.
    static func pictureDetail(hasPicture: Bool, replacesLive: Bool) -> String {
        guard hasPicture else {
            return String(localized: "With the picture App Store Connect has.", comment: "kind:description · Review & Push, a purchase to promote")
        }
        return replacesLive
            ? String(
                localized: "Apple reviews it once you submit it. The one on the App Store stays until then.",
                comment: "kind:description · Review & Push, a promoted purchase's picture"
            )
            : String(localized: "Apple reviews the picture once you submit it.", comment: "kind:description · Review & Push, a purchase to promote")
    }

    /// "It leaves search and Lumen’s page. People can still buy it in the
    /// app."
    static func stopDetail(appName: String) -> String {
        String(
            localized: "It leaves search and \(appName)’s page. People can still buy it in the app.",
            comment: "kind:description · what Stop Promoting does"
        )
    }

    /// "New order", with every purchase in it.
    static func order(_ purchases: [Purchase], before: [Purchase], appID: StoreApp.ID, source: ChangeSource = .you) -> PendingChange {
        let title = String(localized: "New order", comment: "kind:title · Review & Push, promoted purchases")
        let names = purchases.map(\.name).formatted(.list(type: .and, width: .narrow))
        var change = PendingChange(
            id: changeID(.order, appID: appID),
            appID: appID,
            section: .subscriptionPricing,
            group: group,
            title: title,
            oldValue: before.map(\.name).formatted(.list(type: .and, width: .narrow)),
            newValue: names,
            source: source,
            requests: [PromotedOrderWrite(appID: appID, owners: purchases.map(\.owner)).request]
        )
        change.creation = PendingCreation(id: change.id, title: title, detail: names, source: source, fields: [])
        return change
    }

    // MARK: - Proposals

    /// `change` as an assistant sends it: it waits for the person under
    /// Pricing → Promoted, and says why in place of what the push does.
    static func proposed(_ change: PendingChange, why: String?, layers: SuggestionLayers?) -> PendingChange {
        var change = change
        change.awaitingAcceptance = String(localized: "Accept it in Pricing, under Promoted.", comment: "kind:status · Review & Push, an assistant's proposal")
        change.layers = layers
        if let why, !why.isEmpty { change.creation?.detail = why }
        return change
    }

    /// The proposal once the person accepted it: it says what the push
    /// does, and why it was proposed moves to its details.
    static func accepted(_ change: PendingChange, replacesLive: Bool, appName: String) -> PendingChange {
        guard let kind = kind(of: change) else { return change }
        let detail = switch kind {
        case .add, .picture: pictureDetail(hasPicture: picture(in: change) != nil, replacesLive: replacesLive)
        case .stop: stopDetail(appName: appName)
        case .order: change.newValue
        }
        var change = change
        change.awaitingAcceptance = nil
        if let why = change.creation?.detail, why != detail {
            var layers = change.layers ?? SuggestionLayers()
            layers.details = [why, layers.details].compactMap(\.self).joined(separator: "\n")
            change.layers = layers
        }
        change.creation?.detail = detail
        return change
    }

    // MARK: - Parts

    private static func change(
        _ kind: PromotedPurchaseChangeKind, purchase: Purchase, appID: StoreApp.ID, words: Words, requests: [PushRequest], source: ChangeSource
    ) -> PendingChange {
        var change = PendingChange(
            id: changeID(kind, appID: appID, owner: purchase.owner),
            appID: appID,
            section: .subscriptionPricing,
            group: group,
            title: purchase.name,
            oldValue: words.before,
            newValue: words.after,
            source: source,
            requests: requests
        )
        change.creation = PendingCreation(id: change.id, title: words.title, detail: words.detail, source: source, fields: [])
        return change
    }

    private static func upload(
        _ picture: PromotedPictureFile, owner: PromotedPurchaseOwner, appID: StoreApp.ID, folder: PromotedPictureFolder
    ) -> PromotedPicturePush {
        PromotedPicturePush(
            owner: owner, fileName: picture.fileName, fileSize: picture.byteCount,
            path: folder.url(for: picture, appID: appID).path(percentEncoded: false), checksum: picture.checksum
        )
    }

    private static func promoted(with picture: PromotedPictureFile?) -> String {
        guard let picture else { return String(localized: "Promoted", comment: "kind:status") }
        return String(localized: "Promoted, with \(picture.fileName)", comment: "kind:status · a promoted purchase and its picture")
    }
}
