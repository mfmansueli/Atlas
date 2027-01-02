//
//  PricingViewModel+SubscriptionLevels.swift
//  Atlas
//

import Foundation

/// The order of plans in a subscription group: read with the catalog,
/// changed in Change Levels, and queued as one change per group. A new
/// plan that waits in Review & Push takes its level along.
extension PricingViewModel {
    /// A subscription's group with what waits in Review & Push; nil for an
    /// in-app purchase.
    func subscriptionLevels(containing product: PricingProduct) -> SubscriptionLevels? {
        guard !product.isInAppPurchase, let group = catalog?.group(containing: product.id), !group.isInAppPurchases else { return nil }
        return SubscriptionLevels.make(group: group, in: queue, appID: app.id)
    }

    /// The group a new subscription would go into.
    func subscriptionLevels(of group: NewSubscriptionGroup, except changeID: PendingChange.ID? = nil) -> SubscriptionLevels {
        SubscriptionLevels.make(of: group, catalog: catalog, in: queue, appID: app.id, except: changeID)
    }

    /// The group Change Levels shows.
    var shownLevels: SubscriptionLevels? {
        guard let id = levelsGroupID, let group = catalog?.groups.first(where: { $0.id == id }) else { return nil }
        return SubscriptionLevels.make(group: group, in: queue, appID: app.id)
    }

    /// Change Levels… on a subscription's Details tab.
    func openLevels(of product: PricingProduct) {
        levelsGroupID = subscriptionLevels(containing: product)?.groupID
    }

    /// Change Levels' Add to Review & Push: the group's moves as one change
    /// (none when every plan is back where App Store Connect has it), and
    /// new plans' levels in their own.
    func queueLevels(_ wanted: [String: Int], of levels: SubscriptionLevels) {
        levelsGroupID = nil
        guard let groupID = levels.groupID else { return }
        let owned = Set([SubscriptionLevelsChangeBuilder.changeID(groupID: groupID)] + levels.plans.filter(\.isNew).map(\.id))
        let before = queue.changes.filter { owned.contains($0.id) }
        SubscriptionLevelsQueue(app: app, queue: queue).write(wanted, in: levels, source: .you, at: today())
        guard queue.changes.filter({ owned.contains($0.id) }) != before else { return }
        toastUndo = { [weak self] in
            guard let self else { return }
            queue.discard(id: SubscriptionLevelsChangeBuilder.changeID(groupID: groupID))
            queue.upsert(contentsOf: before)
        }
        toast = ToastMessage(
            text: String(localized: "The new order of plans is in Review & Push.", comment: "kind:toast"),
            canUndo: true, actionTitle: String(localized: "Review & Push", comment: "kind:button")
        )
    }
}
