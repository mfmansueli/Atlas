//
//  WaysToPayWait.swift
//  Atlas
//

import Foundation

/// A change in Ways to Pay that waits in Review & Push holds the
/// subscription's prices as they are: it's made from them, and Apple keeps
/// one new price per country at a time.
@MainActor
enum WaysToPayWait {
    /// Why no price of the subscription can be set now; nil when none waits.
    static func stop(in queue: ChangeQueue, productID: String) -> String? {
        guard WayToPay.allCases.contains(where: { queue.change(id: $0.changeID(subscriptionID: productID)) != nil }) else { return nil }
        return String(localized: "A change in Ways to Pay waits in Review & Push. Push or undo it first.", comment: "kind:error")
    }
}
