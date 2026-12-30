//
//  PromotedPurchasesModel+Changes.swift
//  Atlas
//

import Foundation

/// What the person does on the Promoted page: each becomes a change in
/// Review & Push, with Undo.
extension PromotedPurchasesModel {
    /// Promotes a purchase; `picture` is nil when App Store Connect has one.
    func promote(_ owner: PromotedPurchaseOwner, picture: PromotedPictureFile?) {
        change(String(localized: "Added \(name(of: owner)). Nothing is sent yet.", comment: "kind:toast")) {
            queue.put(PromotedPurchaseChangeBuilder.add(purchase(owner), picture: picture, appID: app.id, folder: folder))
        }
        studio.remove(PromotedPictureRun.Key(appID: app.id, owner: owner))
    }

    /// Another picture, for one that's promoted or about to be.
    func setPicture(_ picture: PromotedPictureFile, for owner: PromotedPurchaseOwner) {
        guard content.promotion(of: owner) != nil else {
            promote(owner, picture: picture)
            return
        }
        let replacesLive = PromotedPurchaseStatus(PromotedPurchaseFacts(promotion: content.promotion(of: owner), history: content.history(of: owner))).isLive
        change(String(localized: "New picture for \(name(of: owner)). Nothing is sent yet.", comment: "kind:toast")) {
            queue.put(PromotedPurchaseChangeBuilder.picture(picture, for: purchase(owner), replacesLive: replacesLive, appID: app.id, folder: folder))
        }
        studio.remove(PromotedPictureRun.Key(appID: app.id, owner: owner))
    }

    /// Stop Promoting…: it leaves with the push. One that was only added
    /// goes at once.
    func stop(_ owner: PromotedPurchaseOwner) {
        guard let promotion = content.promotion(of: owner) else {
            change(String(localized: "\(name(of: owner)) won’t be promoted.", comment: "kind:toast")) {
                queue.discard(.add, owner)
            }
            return
        }
        change(String(localized: "\(name(of: owner)) stops being promoted when you push.", comment: "kind:toast")) {
            queue.discard(.picture, owner)
            queue.put(PromotedPurchaseChangeBuilder.stop(purchase(owner), promotionID: promotion.id, appName: app.name, appID: app.id))
        }
    }

    /// Undo on a row that leaves.
    func keepPromoting(_ owner: PromotedPurchaseOwner) {
        queue.discard(.stop, owner)
        queueDidChange()
    }

    // MARK: - Order

    func canMove(_ owner: PromotedPurchaseOwner, by offset: Int) -> Bool {
        let order = state.order
        guard let index = order.firstIndex(of: owner) else { return false }
        return order.indices.contains(index + offset)
    }

    /// ⌥↑, ⌥↓, Move Up and Move Down.
    func move(_ owner: PromotedPurchaseOwner, by offset: Int) {
        let order = state.order
        guard let index = order.firstIndex(of: owner), order.indices.contains(index + offset) else { return }
        setOrder(PromotedOrder.moving(order, from: index, to: index + offset))
    }

    /// Dropped on `target`: it takes that place.
    func move(_ owner: PromotedPurchaseOwner, to target: PromotedPurchaseOwner) {
        let order = state.order
        guard let from = order.firstIndex(of: owner), let destination = order.firstIndex(of: target) else { return }
        setOrder(PromotedOrder.moving(order, from: from, to: destination))
    }

    func undoOrder() {
        queue.discard(.order)
    }

    private func setOrder(_ order: [PromotedPurchaseOwner]) {
        queue.setOrder(order, current: content.order, names: name(of:))
    }

    // MARK: - The assistant's proposals

    /// Why a proposal can't be accepted now; nil when it can.
    func acceptProblem(_ proposal: PendingChange) -> String? {
        guard PromotedPurchaseChangeBuilder.kind(of: proposal) == .add, state.isFull else { return nil }
        return PromotedPurchaseList.fullText
    }

    func accept(_ proposal: PendingChange) {
        guard acceptProblem(proposal) == nil else { return }
        let replacesLive = PromotedPurchaseChangeBuilder.owner(of: proposal).map { state.status(of: $0).isLive } ?? false
        change(String(localized: "Accepted. Nothing is sent yet.", comment: "kind:toast · a suggestion for a promoted purchase")) {
            queue.queue.discard(id: proposal.id)
            queue.queue.upsert(PromotedPurchaseChangeBuilder.accepted(proposal, replacesLive: replacesLive, appName: app.name))
        }
    }

    func dismiss(_ proposal: PendingChange) {
        change(String(localized: "Suggestion dismissed.", comment: "kind:toast")) {
            queue.queue.discard(id: proposal.id)
        }
    }

    // MARK: - Undo

    /// Does `body`, keeps the order right, and offers to put everything
    /// back as it was.
    private func change(_ text: String, _ body: () -> Void) {
        let before = queue.snapshot
        body()
        queueDidChange()
        showToast(ToastMessage(text: text, canUndo: true)) { [weak self] in
            self?.queue.restore(before)
        }
    }
}
