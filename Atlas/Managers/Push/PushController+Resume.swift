//
//  PushController+Resume.swift
//  Atlas
//

import Foundation

/// A change that stopped partway goes on after what App Store Connect
/// already took, unless it was edited since.
extension PushController {
    /// Keeps how far unfinished changes got, so pushing one again after the
    /// sheet closed doesn't repeat what App Store Connect already took.
    func rememberUnfinished() {
        for item in items {
            let keepsNothing = item.mayHaveMadePage == nil && item.oneTimeBatchesBefore.isEmpty
                && item.takenPrices.isEmpty && item.putBackPriceIDs.isEmpty
            if item.status == .done || (!item.hasSentAny && keepsNothing) {
                unfinished[item.id] = nil
            } else {
                unfinished[item.id] = item
            }
        }
    }

    /// `change` as a new row, resuming where an earlier push of it stopped.
    func resumed(_ change: PendingChange) -> PushItem {
        var item = PushItem(change: change)
        guard let earlier = unfinished.removeValue(forKey: change.id) else { return item }
        // What Apple may have made stays true whatever was edited since.
        item.mayHaveMadePage = earlier.mayHaveMadePage
        item.oneTimeBatchesBefore = earlier.oneTimeBatchesBefore
        item.takenPrices = earlier.takenPrices
        item.putBackPriceIDs = earlier.putBackPriceIDs
        guard Self.sentTheSameRequests(earlier, as: change) else { return item }
        item.resume(from: earlier)
        return item
    }

    /// `change` still has the requests `item` already sent, where they were.
    static func sentTheSameRequests(_ item: PushItem, as change: PendingChange) -> Bool {
        let sent = item.change.pushRequests
        let now = change.pushRequests
        return sent.indices.filter(item.hasSent).allSatisfy { now.indices.contains($0) && now[$0] == sent[$0] }
    }
}
