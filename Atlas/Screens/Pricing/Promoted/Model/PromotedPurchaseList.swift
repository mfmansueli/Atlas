//
//  PromotedPurchaseList.swift
//  Atlas
//

import Foundation

/// Everything Pricing → Promoted draws, built from what App Store Connect
/// has and what waits in Review & Push. Pure, so each state is tested
/// without a view.
struct PromotedPurchaseList: Hashable, Sendable {
    var rows: [PromotedPurchaseRow] = []
    var preview = PromotedStorePreview()
    /// How many there are after the push.
    var count = 0
    var hasNewOrder = false
    var isAppMissingCode = false

    /// - Parameters:
    ///   - products: the app's purchases, in the catalog's order.
    ///   - price: "$39.99", when it's known.
    ///   - locale: the language whose App Store texts are shown.
    init(
        state: PromotedPurchasesState, products: [PricingProduct], locale: String, price: (PricingProduct) -> String? = { $0.basePriceText }
    ) {
        let byOwner = Dictionary(
            products.filter { !$0.isQueuedSubscription }.map { (PromotedPurchaseOwner(product: $0), $0) }, uniquingKeysWith: { first, _ in first }
        )
        let order = state.order
        let before = state.orderBefore
        count = order.count
        hasNewOrder = state.queued.order != nil
        isAppMissingCode = state.isAppMissingCode
        rows = state.rows.map { owner in
            let product = byOwner[owner]
            let promotion = state.content.promotion(of: owner)
            let history = state.content.history(of: owner)
            let version = history.next ?? history.live
            let place = order.firstIndex(of: owner)
            let former = before.firstIndex(of: owner)
            return PromotedPurchaseRow(
                owner: owner,
                name: product?.name ?? promotion?.name ?? version?.text(preferring: locale)?.name ?? owner.id,
                line: PromotedPurchaseText.line(product, detail: version?.text(preferring: locale)?.detail, price: product.flatMap(price)),
                picture: PromotedPictureSource(waiting: state.queued.pictures[owner], picture: history.newestPicture),
                status: state.status(of: owner),
                isHiddenByDefault: promotion?.isVisibleForAllUsers == false,
                position: place.map { $0 + 1 },
                formerPosition: hasNewOrder && place != former ? former.map { $0 + 1 } : nil
            )
        }
        preview = Self.preview(rows: rows, state: state, byOwner: byOwner, products: products, locale: locale, price: price)
    }

    /// "3 of 20 promoted": every row, one that leaves with the push too,
    /// unless that would say 21 of 20.
    var title: String {
        let shown = rows.count > PromotedPurchase.limit ? count : rows.count
        return String(localized: "\(shown) of \(PromotedPurchase.limit) promoted", comment: "kind:title · the promoted purchases' card")
    }

    var subtitle: String {
        if isAppMissingCode { return String(localized: "You can get everything ready now.", comment: "kind:description · promoted purchases") }
        if count >= PromotedPurchase.limit { return Self.fullText }
        return count > 1
            ? String(localized: "People see them in this order. Drag to change it.", comment: "kind:description · promoted purchases")
            : String(localized: "People see them in this order.", comment: "kind:description · promoted purchases")
    }

    /// Why Promote Another… is off.
    static var fullText: String {
        String(localized: "20 is the most Apple takes.", comment: "kind:hint · why no other purchase can be promoted")
    }

    // MARK: - Preview

    private static func preview(
        rows: [PromotedPurchaseRow], state: PromotedPurchasesState, byOwner: [PromotedPurchaseOwner: PricingProduct],
        products: [PricingProduct], locale: String, price: (PricingProduct) -> String?
    ) -> PromotedStorePreview {
        func entry(_ row: PromotedPurchaseRow, isLive: Bool) -> PromotedStorePreview.Entry {
            let history = state.content.history(of: row.owner)
            let text = (isLive ? history.live : nil)?.text(preferring: locale) ?? history.versions.first?.text(preferring: locale)
            let product = byOwner[row.owner]
            return PromotedStorePreview.Entry(
                owner: row.owner, name: text?.name ?? row.name, detail: text?.detail ?? product?.durationText, price: product.flatMap(price),
                picture: isLive ? PromotedPictureSource(waiting: nil, picture: history.livePicture ?? history.newestPicture) : row.picture
            )
        }
        let live = rows.filter { $0.status.isLive && !$0.isHiddenByDefault }
        if !live.isEmpty { return PromotedStorePreview(entries: live.map { entry($0, isLive: true) }, moment: .now) }
        let coming = rows.filter { row in
            switch row.status {
            case .notPushed, .waitingForApp, .readyToSubmit, .inReview, .approved: true
            case .leaving, .rejected, .needsPicture, .onAppStore: false
            }
        }
        if !coming.isEmpty {
            return PromotedStorePreview(entries: coming.map { entry($0, isLive: false) }, moment: state.isAppMissingCode ? .onceBuilt : .onceApproved)
        }
        if rows.contains(where: { !$0.isLeaving }) { return PromotedStorePreview(moment: .nothing) }
        let candidates = products.filter(\.canBePromoted)
        guard let example = candidates.first(where: { $0.period == .oneYear }) ?? candidates.first else { return PromotedStorePreview() }
        return PromotedStorePreview(
            entries: [PromotedStorePreview.Entry(
                owner: PromotedPurchaseOwner(product: example), name: example.name, detail: example.durationText, price: price(example), picture: .missing
            )],
            moment: .example
        )
    }
}
