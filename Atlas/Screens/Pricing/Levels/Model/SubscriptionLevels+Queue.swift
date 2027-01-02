//
//  SubscriptionLevels+Queue.swift
//  Atlas
//

import Foundation

extension SubscriptionLevels {
    /// App Store Connect's group with what waits in Review & Push: moved
    /// plans at their new level, and new plans that go into it.
    @MainActor
    static func make(group: PricingProductGroup, in queue: ChangeQueue, appID: StoreApp.ID) -> Self {
        let queued = queue.change(id: SubscriptionLevelsChangeBuilder.changeID(groupID: group.id))
            .map(SubscriptionLevelsChangeBuilder.levels(in:)) ?? [:]
        let plans = group.products.map { product in
            SubscriptionLevelPlan(
                id: product.id, name: product.name, productID: product.productID, durationText: product.durationText,
                current: product.groupLevel, level: queued[product.id] ?? product.groupLevel, isWithAppReview: product.isWithAppReview
            )
        }
        let new = newPlans(in: queue, appID: appID) { $0 == group.id }
        return Self(groupID: group.id, groupName: group.name, plans: ordered(plans + new))
    }

    /// The group a new plan goes into: one App Store Connect has, or a new
    /// one, which may already have other new plans of Review & Push.
    @MainActor
    static func make(
        of group: NewSubscriptionGroup, catalog: PricingCatalog?, in queue: ChangeQueue, appID: StoreApp.ID, except changeID: PendingChange.ID? = nil
    ) -> Self {
        switch group {
        case let .existing(id, name):
            let listed = catalog?.groups.first { $0.id == id }
                ?? PricingProductGroup(id: id, name: name, isInAppPurchases: false, products: [])
            var levels = make(group: listed, in: queue, appID: appID)
            levels.plans.removeAll { $0.id == changeID }
            return levels
        case let .new(name, _):
            let name = NewSubscription.trimmed(name)
            let token = SubscriptionGroupPlaceholder.placeholder(appID: appID, referenceName: name)
            let plans = newPlans(in: queue, appID: appID) { $0 == token }.filter { $0.id != changeID }
            return Self(groupID: nil, groupName: name, plans: ordered(plans))
        }
    }

    /// The new plans of Review & Push whose group is the one asked for.
    @MainActor
    private static func newPlans(in queue: ChangeQueue, appID: StoreApp.ID, isGroup: (String) -> Bool) -> [SubscriptionLevelPlan] {
        NewSubscriptionChangeBuilder.queued(in: queue, appID: appID).compactMap { change in
            guard let placement = NewSubscriptionChangeBuilder.placement(of: change), isGroup(placement.groupID) else { return nil }
            return SubscriptionLevelPlan(
                id: change.id, name: change.title, productID: NewSubscriptionChangeBuilder.productID(of: change) ?? "",
                durationText: placement.period?.title ?? "", level: placement.level, isNew: true
            )
        }
    }

    private static func ordered(_ plans: [SubscriptionLevelPlan]) -> [SubscriptionLevelPlan] {
        plans.enumerated().sorted { lhs, rhs in
            let left = lhs.element.current ?? lhs.element.level ?? .max, right = rhs.element.current ?? rhs.element.level ?? .max
            return left == right ? lhs.offset < rhs.offset : left < right
        }.map(\.element)
    }
}
