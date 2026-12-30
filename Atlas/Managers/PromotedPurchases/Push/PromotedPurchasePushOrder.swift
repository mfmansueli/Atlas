//
//  PromotedPurchasePushOrder.swift
//  Atlas
//

import Foundation

/// The order an app's promoted purchase changes go in, whatever order they
/// were made in: those that stop first (Apple takes 20 at once, so one can
/// take another's place), then the added ones and their pictures, then the
/// new order, which needs the IDs those got. They take the places these
/// changes had in the push; everything else stays put.
enum PromotedPurchasePushOrder {
    static func sorted(_ changes: [PendingChange]) -> [PendingChange] {
        var ordered: [StoreApp.ID: [PendingChange]] = [:]
        for change in changes where PromotedPurchaseChangeBuilder.owns(change) {
            ordered[change.appID, default: []].append(change)
        }
        for (appID, own) in ordered {
            ordered[appID] = own.enumerated().sorted { first, second in
                let left = rank(first.element)
                let right = rank(second.element)
                return left == right ? first.offset < second.offset : left < right
            }.map(\.element)
        }
        return changes.map { change in
            guard PromotedPurchaseChangeBuilder.owns(change), var own = ordered[change.appID], !own.isEmpty else { return change }
            let next = own.removeFirst()
            ordered[change.appID] = own
            return next
        }
    }

    private static func rank(_ change: PendingChange) -> Int {
        switch PromotedPurchaseChangeBuilder.kind(of: change) {
        case .stop: 0
        case .add, .picture, nil: 1
        case .order: 2
        }
    }
}
