//
//  PromotedQueuedChanges.swift
//  Atlas
//

import Foundation

/// What waits in Review & Push about an app's promoted purchases, read back
/// out of the queue. An assistant's proposals nobody accepted yet are kept
/// apart: they change nothing on the page.
struct PromotedQueuedChanges: Hashable, Sendable {
    /// Added, in the order they were, with the picture each brings.
    private(set) var added: [PromotedPurchaseOwner] = []
    /// The picture each purchase's change uploads.
    private(set) var pictures: [PromotedPurchaseOwner: PromotedPicturePush] = [:]
    private(set) var stopped: Set<PromotedPurchaseOwner> = []
    private(set) var order: [PromotedPurchaseOwner]?
    /// Proposals waiting for the person.
    private(set) var proposals: [PendingChange] = []

    init(_ changes: [PendingChange]) {
        for change in changes {
            guard let kind = PromotedPurchaseChangeBuilder.kind(of: change) else { continue }
            guard change.awaitingAcceptance == nil else {
                proposals.append(change)
                continue
            }
            note(change, kind: kind)
        }
    }

    private mutating func note(_ change: PendingChange, kind: PromotedPurchaseChangeKind) {
        if kind == .order {
            order = PromotedPurchaseChangeBuilder.order(in: change)
            return
        }
        guard let owner = PromotedPurchaseChangeBuilder.owner(of: change) else { return }
        if let picture = PromotedPurchaseChangeBuilder.picture(in: change) { pictures[owner] = picture }
        switch kind {
        case .add: added.append(owner)
        case .stop: stopped.insert(owner)
        case .picture, .order: break
        }
    }

    /// How many changes the person has waiting.
    var count: Int {
        added.count + stopped.count + (order == nil ? 0 : 1) + pictures.keys.count { !added.contains($0) }
    }
}
