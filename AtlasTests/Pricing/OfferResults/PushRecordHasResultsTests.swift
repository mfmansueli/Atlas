//
//  PushRecordHasResultsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// View Results and Activity's Results show for offer pushes too (board
/// 101), not only for prices.
@MainActor
@Suite("Offer results: View Results after an offer push")
struct PushRecordHasResultsTests {
    private let appID = DebugFixtures.AppID.lumen

    private func change(_ id: String, section: AppWorkspaceSection = .subscriptionPricing) -> PendingChange {
        PendingChange(id: id, appID: appID, section: section, group: "Group", title: "Title", oldValue: "a", newValue: "b", requests: [])
    }

    @Test(
        "Measured offers have results",
        arguments: [
            "introductoryOffer.0450000001.lumen.annual",
            "promotionalOffer.0450000001.lumen.annual.winter",
            "winBackOffer.0450000001.lumen.annual.123",
            "offerCode.0450000001.lumen.annual.SPRING",
        ]
    )
    func measuredOffers(id: String) {
        let offer = change(id)
        #expect(offer.isMeasuredOffer)
        #expect(offer.hasResults)
        #expect(PushRecord(date: .now, appID: appID, appName: "Lumen", title: "Push", pushed: [offer]).hasResults)
    }

    @Test("A store-page push has none")
    func storePageHasNone() {
        let listing = change("storePage.0450000001.version.v1.en-US.description", section: .storePage)
        #expect(!listing.hasResults)
        #expect(!PushRecord(date: .now, appID: appID, appName: "Lumen", title: "Push", pushed: [listing]).hasResults)
    }

    @Test("An offer ID outside Subscription Pricing isn't measured")
    func otherSection() {
        #expect(!change("offerCode.0450000001.lumen.life.SPRING", section: .storePage).isMeasuredOffer)
    }

    @Test("Prices still have results")
    func pricesHaveResults() {
        let price = change(PriceChangeFactory.changeID(productID: SamplePricingCatalog.lumenAnnualID, territoryID: "USA"))
        #expect(price.hasResults)
    }
}
#endif
