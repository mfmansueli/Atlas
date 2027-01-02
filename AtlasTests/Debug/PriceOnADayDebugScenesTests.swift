//
//  PriceOnADayDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The DEBUG scenes of an in-app purchase's and the app's prices on a later
/// day, and of a group's order of plans.
@MainActor
@Suite("DEBUG scenes · prices on a day and plan levels")
struct PriceOnADayDebugScenesTests {
    @Test(arguments: ["pr-prod-life-later", "pr-prod-life-date", "pr-prod-life-start"])
    func aPurchasesScenesOpen(_ id: String) {
        #expect(PurchaseScheduleDebugScenes.ids.contains(id))
        #expect(PurchaseScheduleDebugScenes.view(for: id) != nil)
        #expect(PricesByCountryDebugScenes.view(for: id) == nil)
    }

    @Test(arguments: ["app-price-scheduled", "app-price-dated", "app-price-dated-sheet"])
    func theAppsScenesOpen(_ id: String) {
        #expect(AppPriceDebugScenes.ids.contains(id))
        #expect(AppPriceDebugScenes.view(for: id) != nil)
    }

    @Test(arguments: ["pr-levels", "pr-levels-queued", "pr-newsub-level"])
    func theLevelsScenesOpen(_ id: String) {
        #expect(SubscriptionLevelsDebugScenes.ids.contains(id))
        #expect(SubscriptionLevelsDebugScenes.view(for: id) != nil)
    }
}
#endif
