//
//  SubscriptionLevelsDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The order of plans in Lumen Plus as DEBUG scenes.
///
/// - `pr-levels`: Order of Plans over Lumen Plus Annual's Details tab,
///   both plans at level 1.
/// - `pr-levels-queued`: the Details tab with Monthly's move to level 2
///   waiting in Review & Push.
/// - `pr-newsub-level`: Create Subscription into Lumen Plus, with its
///   level.
enum SubscriptionLevelsDebugScenes {
    static let ids = ["pr-levels", "pr-levels-queued", "pr-newsub-level"]

    private static let annual = SamplePricingCatalog.lumenAnnualID
    private static let monthly = SamplePricingCatalog.lumenMonthlyID

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "pr-levels":
            PricingDebugScenes.scene(launch: PricingDebugLaunch(productTab: .details, sheet: .levels(productID: annual)))
        case "pr-levels-queued":
            PricingDebugScenes.scene(launch: PricingDebugLaunch(productID: monthly, productTab: .details, levels: [monthly: 2]))
        case "pr-newsub-level":
            PricingDebugScenes.scene(launch: PricingDebugLaunch(showsProducts: true, sheet: .newSubscription))
        default:
            nil
        }
    }
}
#endif
