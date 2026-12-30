//
//  SampleLedger+Promoted.swift
//  Atlas
//

import Foundation

/// The purchases promoted, taken off and put in order in the sample.
extension SampleLedger {
    func applying(to content: PromotedPurchasesContent, appID: StoreApp.ID) -> PromotedPurchasesContent {
        let queued = PromotedQueuedChanges(record.pushed.filter { $0.appID == appID })
        guard queued.count > 0 else { return content }
        var content = content
        for owner in queued.added where content.promotion(of: owner) == nil {
            content.promotions.append(PromotedPurchase(id: "sample-\(owner.key)", owner: owner, review: .prepareForSubmission))
        }
        content.promotions.removeAll { queued.stopped.contains($0.owner) }
        let order = PromotedOrder.applying(queued.order, to: content.order)
        content.promotions.sort { (order.firstIndex(of: $0.owner) ?? 0) < (order.firstIndex(of: $1.owner) ?? 0) }
        return content
    }
}
