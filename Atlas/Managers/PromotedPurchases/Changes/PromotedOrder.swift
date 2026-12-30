//
//  PromotedOrder.swift
//  Atlas
//

import Foundation

/// The order people see promoted purchases in: App Store Connect's, then
/// those just added, then whatever the person moved.
enum PromotedOrder {
    /// Without a new order: App Store Connect's without those that stop,
    /// then the added ones.
    static func natural(
        current: [PromotedPurchaseOwner], added: [PromotedPurchaseOwner], stopped: Set<PromotedPurchaseOwner>
    ) -> [PromotedPurchaseOwner] {
        let kept = current.filter { !stopped.contains($0) }
        return kept + added.filter { !kept.contains($0) }
    }

    /// `asked` with what it no longer has left out, and what it doesn't
    /// know yet put after the one before it in `natural`.
    static func applying(_ asked: [PromotedPurchaseOwner]?, to natural: [PromotedPurchaseOwner]) -> [PromotedPurchaseOwner] {
        guard let asked else { return natural }
        var result = asked.filter(natural.contains)
        for (index, owner) in natural.enumerated() where !result.contains(owner) {
            let before = natural[..<index].last { result.contains($0) }
            let place = before.flatMap { result.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
            result.insert(owner, at: place)
        }
        return result
    }

    /// `order` with the one at `source` moved to `destination`, both places
    /// in the list as it is now.
    static func moving(_ order: [PromotedPurchaseOwner], from source: Int, to destination: Int) -> [PromotedPurchaseOwner] {
        guard order.indices.contains(source), order.indices.contains(destination), source != destination else { return order }
        var order = order
        order.insert(order.remove(at: source), at: destination)
        return order
    }
}
