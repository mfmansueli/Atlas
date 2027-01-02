//
//  SampleLedger+Levels.swift
//  Atlas
//

import Foundation

/// The orders of plans pushed in the sample, laid over its groups.
extension SampleLedger {
    func applying(to catalog: PricingCatalog) -> PricingCatalog {
        var catalog = catalog
        for index in catalog.groups.indices where !catalog.groups[index].isInAppPurchases {
            let id = SubscriptionLevelsChangeBuilder.changeID(groupID: catalog.groups[index].id)
            guard let change = pushed(id).first(where: { $0.id == id }) else { continue }
            let levels = SubscriptionLevelsChangeBuilder.levels(in: change)
            for product in catalog.groups[index].products.indices {
                guard let level = levels[catalog.groups[index].products[product].id] else { continue }
                catalog.groups[index].products[product].groupLevel = level
            }
        }
        return catalog
    }
}
