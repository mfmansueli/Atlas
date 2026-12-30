//
//  PromotedPurchaseQueue.swift
//  Atlas
//

import Foundation

/// Adds and takes back an app's promoted purchase changes in the queue, for
/// the page and for assistants alike, and keeps the order change honest:
/// it's there only while the order differs from what App Store Connect
/// would show anyway.
@MainActor
struct PromotedPurchaseQueue {
    typealias Purchase = PromotedPurchaseChangeBuilder.Purchase

    let appID: StoreApp.ID
    let queue: ChangeQueue

    var waiting: PromotedQueuedChanges {
        PromotedQueuedChanges(queue.changes(for: appID, section: .subscriptionPricing))
    }

    func change(_ kind: PromotedPurchaseChangeKind, _ owner: PromotedPurchaseOwner? = nil) -> PendingChange? {
        queue.change(id: PromotedPurchaseChangeBuilder.changeID(kind, appID: appID, owner: owner))
    }

    /// The person's change, in place of an assistant's proposal for the
    /// same thing: they decided, so there's nothing left to compare.
    func put(_ change: PendingChange) {
        if !change.source.isAssistant, queue.change(id: change.id)?.source.isAssistant == true { queue.discard(id: change.id) }
        queue.upsert(change)
    }

    func discard(_ kind: PromotedPurchaseChangeKind, _ owner: PromotedPurchaseOwner? = nil) {
        queue.discard(id: PromotedPurchaseChangeBuilder.changeID(kind, appID: appID, owner: owner))
    }

    /// Everything waiting about promoted purchases, to put back with Undo.
    var snapshot: [PendingChange] {
        queue.changes(for: appID, section: .subscriptionPricing).filter(PromotedPurchaseChangeBuilder.owns)
    }

    func restore(_ snapshot: [PendingChange]) {
        queue.discard(ids: self.snapshot.map(\.id))
        queue.upsert(contentsOf: snapshot)
    }

    /// The order as it would be after a push, first to last.
    func order(current: [PromotedPurchaseOwner]) -> [PromotedPurchaseOwner] {
        let waiting = waiting
        return PromotedOrder.applying(waiting.order, to: natural(current: current, waiting: waiting))
    }

    /// Queues `order`, or takes the order change back when it's the one
    /// App Store Connect would show anyway.
    func setOrder(_ order: [PromotedPurchaseOwner], current: [PromotedPurchaseOwner], names: (PromotedPurchaseOwner) -> String, source: ChangeSource = .you) {
        let natural = natural(current: current, waiting: waiting)
        let applied = PromotedOrder.applying(order, to: natural)
        guard applied != natural else {
            discard(.order)
            return
        }
        let change = PromotedPurchaseChangeBuilder.order(
            applied.map { Purchase(owner: $0, name: names($0)) }, before: natural.map { Purchase(owner: $0, name: names($0)) },
            appID: appID, source: source
        )
        guard self.change(.order)?.requests != change.requests || self.change(.order)?.newValue != change.newValue else { return }
        put(change)
    }

    /// After something was added, stopped or taken back: the order change
    /// lists what there is now, or goes.
    func reconcileOrder(current: [PromotedPurchaseOwner], names: (PromotedPurchaseOwner) -> String) {
        guard let change = change(.order), change.awaitingAcceptance == nil, let asked = PromotedPurchaseChangeBuilder.order(in: change) else { return }
        setOrder(asked, current: current, names: names, source: change.source)
    }

    /// What's queued for things App Store Connect already has or no longer
    /// has goes: a stop of a promotion that left, or adding one that's there.
    func dropSettled(_ content: PromotedPurchasesContent) {
        guard !queue.isPushing else { return }
        let promoted = Set(content.order)
        let settled = queue.changes(for: appID, section: .subscriptionPricing).filter { change in
            guard let owner = PromotedPurchaseChangeBuilder.owner(of: change) else { return false }
            switch PromotedPurchaseChangeBuilder.kind(of: change) {
            case .stop, .picture: return !promoted.contains(owner)
            case .add: return promoted.contains(owner) && PromotedPurchaseChangeBuilder.picture(in: change) == nil
            case .order, nil: return false
            }
        }
        queue.discard(ids: settled.map(\.id))
    }

    private func natural(current: [PromotedPurchaseOwner], waiting: PromotedQueuedChanges) -> [PromotedPurchaseOwner] {
        PromotedOrder.natural(current: current, added: waiting.added, stopped: waiting.stopped)
    }
}
