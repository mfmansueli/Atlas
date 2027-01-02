//
//  CountryPriceRowTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

@MainActor
@Suite("Prices by Country: how it's set")
struct CountryPriceRowTests {
    private typealias Fixtures = CountryPriceRowFixtures

    @Test func howItsSetReadsTodayAndTheQueue() throws {
        #expect(try Fixtures.row("USA", current: "39.99", isBase: true, queued: Fixtures.queued("34.99")).source == .basePrice)
        #expect(try Fixtures.row("JPN", current: "6800").source == .automatic)
        #expect(try Fixtures.row("DEU", current: "44.99", followsApple: false).source == .setByYou)
        #expect(try Fixtures.row("JPN", current: "6800", queued: Fixtures.queued("5800")).source == .setByYou)
        #expect(try Fixtures.row("BRA", current: "249.90", queued: Fixtures.queued("129.90", source: .suggestion)).source == .acceptedSuggestion)
        #expect(try Fixtures.row(
            "BRA", current: "249.90", queued: Fixtures.queued("139.90", source: .suggestion), suggested: "129.90"
        ).source == .adjustedSuggestion)
        #expect(try Fixtures.row("DEU", current: "44.99", followsApple: false, queued: Fixtures.queued("42.99", automatic: true)).source == .automatic)
    }

    @Test func aWaitingChangeShowsItsPriceAndWhatItWas() throws {
        let row = try Fixtures.row("BRA", current: "249.90", queued: Fixtures.queued("199.90"))
        #expect(row.isPending)
        #expect(row.shownPriceText == "R$ 199,90")
        #expect(row.wasText == "was R$ 249,90")
        #expect(try Fixtures.row("BRA", current: "249.90").wasText == nil)
    }

    @Test func theChangeColumnShowsTheSuggestionThenWhatWaits() throws {
        let suggested = try Fixtures.row("BRA", current: "249.90", suggestion: "129.90")
        #expect(suggested.shownChange?.direction == .decrease)
        let waiting = try Fixtures.row("BRA", current: "249.90", queued: Fixtures.queued("299.90"))
        #expect(waiting.shownChange?.direction == .increase)
        #expect(try Fixtures.row("JPN", current: "6800").shownChange == nil)
    }

    @Test func aScheduledPriceIsAChangeToCome() throws {
        var row = try Fixtures.row("JPN", current: "600")
        row.scheduled = SubscriptionPricesFixtures.scheduled()
        #expect(row.shownPriceText == "¥600")
        #expect(row.scheduledText == "¥800 from \(WaysToPayText.shortDay("2027-01-05"))")
        #expect(row.shownChange?.direction == .increase)
        #expect(row.isChanging)
        #expect(!row.isPending)
        #expect(row.canCancelScheduled)
        #expect(row.scheduledNote == "¥800 from \(WaysToPayText.shortDay("2027-01-05")). A new price takes its place.")

        row.queued = QueuedCountryPrice(price: 600, isAutomatic: false, source: .you, cancelsScheduled: true)
        #expect(!row.canCancelScheduled)
        #expect(row.wasText == "was ¥800 from \(WaysToPayText.shortDay("2027-01-05"))")
        #expect(row.scheduledNote == "¥800 from \(WaysToPayText.shortDay("2027-01-05")) goes when you push.")
        // How it's set stays: only the later price goes.
        #expect(row.source == .automatic)

        row.queued = Fixtures.queued("700")
        #expect(row.scheduledNote == "It takes the place of ¥800 from \(WaysToPayText.shortDay("2027-01-05")).")
        #expect(row.wasText == "was ¥600")
    }

    /// Ending the test takes its scheduled price away, not the row.
    @Test func aPriceTestsOwnPriceIsntCancelledHere() throws {
        var row = try Fixtures.row("JPN", current: "600")
        row.scheduled = SubscriptionPricesFixtures.scheduled()
        row.priceTest = CountryPriceTestNote(
            role: .test, testID: "pt-1", regionTitle: "Asia Pacific", comparisonTitle: nil, endsOn: PriceTestFixtures.today, countryCount: 1
        )
        #expect(!row.canCancelScheduled)
    }

    @Test func theOtherWaysToPayAreSaid() throws {
        var row = try Fixtures.row("BRA", current: "199.90")
        #expect(row.monthlyPlanNote == nil)
        #expect(row.groupPricesNote == nil)
        row.monthlyPlan = Fixtures.point("19.90")
        row.groupPrices = CountryGroupPrices(steps: [
            GroupPriceStep(fromSeats: 2, price: PricingFixtures.money("179.90"), pricePointID: "p2"),
            GroupPriceStep(fromSeats: 10, price: PricingFixtures.money("159.90"), pricePointID: "p10"),
        ])
        #expect(row.monthlyPlanNote == "People can also pay R$ 19,90 a month for 12 months.")
        #expect(row.groupPricesNote == "Groups keep paying less: R$ 179,90 from 2 seats and R$ 159,90 from 10 seats.")
        #expect(!row.canCancelScheduled)
    }

    /// Today's price can always be set; another one only where the groups
    /// and the monthly payments still fit it.
    @Test func aPriceThatBreaksAnotherWayToPayStops() throws {
        var row = try Fixtures.row("BRA", current: "199.90")
        #expect(row.stop(at: PricingFixtures.money("99.90")) == nil)
        row.groupPrices = CountryGroupPrices(steps: [GroupPriceStep(fromSeats: 2, price: PricingFixtures.money("179.90"), pricePointID: "p2")])
        #expect(row.stop(at: PricingFixtures.money("199.90")) == nil)
        #expect(row.stop(at: PricingFixtures.money("189.90")) == nil)
        #expect(row.stop(at: PricingFixtures.money("179.90")) == "Groups in Brazil pay R$ 179,90 from 2 seats. Go above it, or change both in Ways to Pay.")
        // Their steps couldn't be read: nothing is sent that would drop them.
        row.groupPrices = CountryGroupPrices(steps: nil)
        #expect(row.stop(at: PricingFixtures.money("189.90")) == "Brazil has group prices, and this price would remove them. Change both in Ways to Pay.")
    }

    @Test func findMatchesTheRegionToo() throws {
        let row = try Fixtures.row("BRA", current: "249.90")
        #expect(row.matches(search: "americas"))
        #expect(row.matches(search: "BRL"))
        #expect(!row.matches(search: "Europe"))
    }

    @Test func dollarsAreRoundedPastTen() {
        #expect(CountryPriceRow.dollarsText(Decimal(string: "46.2")) == "≈ $46")
        #expect(CountryPriceRow.dollarsText(Decimal(string: "4.99")) == "≈ $4.99")
        #expect(CountryPriceRow.dollarsText(nil) == "—")
    }

    @Test func theRowBuilderHidesDismissedAndQueuedSuggestions() async throws {
        let model = await PricingModelFixtures.viewModel()
        await model.productsTask?.value
        let annual = SamplePricingCatalog.lumenAnnualID
        let rows = try #require(model.countryRows(productID: annual))
        let suggested = try #require(rows.first { $0.hasSuggestion })

        model.dismissCountrySuggestion(productID: annual, territoryID: suggested.id)
        let after = try #require(model.countryRow(productID: annual, territoryID: suggested.id))
        #expect(!after.hasSuggestion)
        #expect(model.modes.dismissedCountries(productID: annual, appID: model.app.id) == [suggested.id])
    }
}
#endif
