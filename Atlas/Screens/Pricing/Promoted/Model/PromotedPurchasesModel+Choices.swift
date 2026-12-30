//
//  PromotedPurchasesModel+Choices.swift
//  Atlas
//

import Foundation

/// What a purchase can be promoted with, for the sheets.
extension PromotedPurchasesModel {
    /// The purchases Promote a Purchase… lists: every one that isn't
    /// promoted, then those Apple hasn't approved, off and with the reason.
    var choices: [PricingProduct] {
        let promoted = Set(state.rows)
        let others = products().filter { !$0.isQueuedSubscription && !promoted.contains(PromotedPurchaseOwner(product: $0)) }
        return others.filter(\.canBePromoted) + others.filter { !$0.canBePromoted }
    }

    /// "Subscription · $39.99 a year", or why it can't be chosen.
    func choiceDetail(_ product: PricingProduct) -> String {
        product.canBePromoted
            ? PromotedPurchaseText.kindLine(product, price: price(product))
            : String(localized: "Apple hasn’t approved it yet", comment: "kind:hint · why a purchase can't be promoted")
    }

    /// The picture App Store Connect has for a purchase, or the one waiting
    /// in Review & Push.
    func currentPicture(of owner: PromotedPurchaseOwner) -> PromotedPictureSource {
        PromotedPictureSource(waiting: queue.waiting.pictures[owner], picture: history(of: owner)?.newestPicture)
    }

    /// Why `picture` can't be this purchase's: another one has it.
    func conflict(of picture: PromotedPictureFile?, for owner: PromotedPurchaseOwner?) -> String? {
        guard let picture, let owner, let other = state.owner(usingPictureWith: picture.checksum, except: owner) else { return nil }
        return String(localized: "\(name(of: other)) has this picture. Apple wants a different one for each.", comment: "kind:error · a promoted purchase's picture")
    }
}
