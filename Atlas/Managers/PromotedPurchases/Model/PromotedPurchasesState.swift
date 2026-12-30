//
//  PromotedPurchasesState.swift
//  Atlas
//

import Foundation

/// An app's promoted purchases as the page and the assistant's tools see
/// them: what App Store Connect has, with what waits in Review & Push on
/// top. Nothing here is a guess: every row's status and the order come out
/// of these two.
struct PromotedPurchasesState: Hashable, Sendable {
    var content = PromotedPurchasesContent()
    var queued = PromotedQueuedChanges([])
    /// The app can't finish a purchase made on the App Store yet.
    var isAppMissingCode = false
    /// Pictures uploaded into versions Apple had rejected
    /// (`PromotedPictureLedger`).
    var replacedPictureIDs: Set<String> = []

    /// First to last, as a push would leave them.
    var order: [PromotedPurchaseOwner] {
        PromotedOrder.applying(queued.order, to: PromotedOrder.natural(current: content.order, added: queued.added, stopped: queued.stopped))
    }

    /// The same without the new order: what "was 2nd" compares with.
    var orderBefore: [PromotedPurchaseOwner] {
        PromotedOrder.natural(current: content.order, added: queued.added, stopped: queued.stopped)
    }

    /// The page's rows: the order, with those that leave still in their
    /// place until the push.
    var rows: [PromotedPurchaseOwner] {
        PromotedOrder.applying(order, to: PromotedOrder.natural(current: content.order, added: queued.added, stopped: []))
    }

    /// There's no room for another: Apple takes 20.
    var isFull: Bool { order.count >= PromotedPurchase.limit }

    func isPromoted(_ owner: PromotedPurchaseOwner) -> Bool {
        content.promotion(of: owner) != nil || queued.added.contains(owner)
    }

    func facts(of owner: PromotedPurchaseOwner) -> PromotedPurchaseFacts {
        PromotedPurchaseFacts(
            promotion: content.promotion(of: owner),
            history: content.history(of: owner),
            isQueuedToStop: queued.stopped.contains(owner),
            hasQueuedPicture: queued.pictures[owner] != nil,
            isAppMissingCode: isAppMissingCode,
            replacedPictureIDs: replacedPictureIDs
        )
    }

    func status(of owner: PromotedPurchaseOwner) -> PromotedPurchaseStatus {
        PromotedPurchaseStatus(facts(of: owner))
    }

    /// Another purchase whose waiting picture is the same file: Apple wants
    /// each promoted purchase to have its own.
    func owner(usingPictureWith checksum: String, except owner: PromotedPurchaseOwner) -> PromotedPurchaseOwner? {
        queued.pictures.first { $0.key != owner && $0.value.checksum == checksum }?.key
    }
}
