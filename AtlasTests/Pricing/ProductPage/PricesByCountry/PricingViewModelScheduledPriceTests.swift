//
//  PricingViewModelScheduledPriceTests.swift
//  Atlas
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Prices by Country where App Store Connect has a price for a later day
/// (Japan), a year paid monthly (Brazil) and group prices (Germany):
/// taking the scheduled price away, replacing it, and what's left alone.
@MainActor
@Suite("Prices by Country: scheduled prices")
struct PricingViewModelScheduledPriceTests {
    private let queue = ChangeQueue()
    private let annual = SamplePricingCatalog.lumenAnnualID

    private func model() async -> PricingViewModel {
        let model = await PricingModelFixtures.viewModel(queue: queue, services: SamplePricingServices(hasLaterPrices: true))
        await model.productsTask?.value
        return model
    }

    private func row(_ model: PricingViewModel, _ territoryID: String) throws -> CountryPriceRow {
        try #require(model.countryRow(productID: annual, territoryID: territoryID))
    }

    private var japansChange: PendingChange? {
        queue.change(id: PriceChangeFactory.changeID(productID: annual, territoryID: "JPN"))
    }

    @Test func theRowSaysFromWhichDay() async throws {
        let japan = try await row(model(), "JPN")
        #expect(japan.scheduledText?.hasSuffix("from \(WaysToPayText.shortDay("2027-01-05"))") == true, "\(japan.scheduledText ?? "")")
        #expect(japan.canCancelScheduled)
        #expect(japan.suggestion == nil)
    }

    @Test func cancelTakesItAwayAndUndoBringsItBack() async throws {
        let model = await model()
        await model.cancelScheduledPrice(productID: annual, territoryID: "JPN")

        let change = try #require(japansChange)
        #expect(change.requests.compactMap(ScheduledPriceRemoval.init).map(\.price.id) == ["debug-later-JPN"])
        #expect(change.requests.count == 1)
        #expect(change.creation?.fields.first?.oldValue.hasSuffix("from \(WaysToPayText.shortDay("2027-01-05"))") == true)
        let cancelled = try row(model, "JPN")
        #expect(cancelled.isPending)
        #expect(cancelled.pendingChange == nil)
        #expect(cancelled.wasText?.contains("from \(WaysToPayText.shortDay("2027-01-05"))") == true)
        #expect(model.toast?.canUndo == true)

        model.undoCountryChange(productID: annual, territoryID: "JPN")
        #expect(queue.changes.isEmpty)
        #expect(try row(model, "JPN").canCancelScheduled)
    }

    /// Apple keeps one per country: the new price goes after the delete.
    @Test func aNewPriceTakesItsPlace() async throws {
        let model = await model()
        let current = try row(model, "JPN").current.customerPrice
        let point = try #require(model.countryPricePoints(productID: annual, territoryID: "JPN").last { $0.customerPrice < current })
        await model.setCountryPrice(.price(point.customerPrice), productID: annual, territoryID: "JPN")

        let requests = try #require(japansChange?.requests)
        #expect(requests.count == 1, "The push takes the scheduled one away before it")
        let price = try #require(requests.first.flatMap(SubscriptionPriceCreateRequest.init))
        #expect(price.territoryID == "JPN")
        #expect(price.atlas?.replaces?.id == "debug-later-JPN")
    }

    /// Accepting every suggestion keeps the groups' prices: a country whose
    /// new price would break them is left as it is.
    @Test func groupPricesGoAlongOrStayAsTheyAre() async throws {
        let model = await model()
        let germany = try row(model, "DEU")
        let steps = try #require(germany.groupPrices?.steps)
        #expect(steps.map(\.fromSeats) == [2])
        await model.acceptPriceSuggestion(productID: annual)
        #expect(!queue.changes.isEmpty)
        if let change = queue.change(id: PriceChangeFactory.changeID(productID: annual, territoryID: "DEU")) {
            #expect(change.requests.compactMap(SubscriptionPriceCreateRequest.init).allSatisfy { $0.steps == steps })
            #expect(change.blockedReason == nil)
        }
        #expect(try row(model, "BRA").monthlyPlan != nil)
    }

    /// A price no higher than the groups pay waits and says why: it never goes.
    @Test func aPriceUnderTheGroupsIsBlocked() async throws {
        let model = await model()
        let step = try #require(try row(model, "DEU").groupPrices?.steps?.first)
        await model.setCountryPrice(.price(step.price), productID: annual, territoryID: "DEU")
        let change = try #require(queue.change(id: PriceChangeFactory.changeID(productID: annual, territoryID: "DEU")))
        #expect(change.blockedReason?.hasPrefix("Groups in Germany pay ") == true)
    }
}
#endif
