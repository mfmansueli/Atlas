//
//  MonthlyPlanEditorTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Setting up and changing "Pay monthly, stay 12 months".
@MainActor
@Suite("Monthly plan editor")
struct MonthlyPlanEditorTests {
    private typealias Fixtures = WaysToPayFixtures

    private let reader = FakeWaysToPayReader()

    private func editor(_ ways: WaysToPay = Fixtures.ways(), queued: MonthlyPlanDraft? = nil) async -> MonthlyPlanEditor {
        reader.answer = ways
        let editor = MonthlyPlanEditor(product: Fixtures.yearly, ways: ways, reader: reader, queued: queued)
        await editor.load()
        return editor
    }

    /// Germany, a tenth of its yearly price, everywhere Apple allows.
    @Test func itStartsWithAPriceThatFits() async throws {
        let editor = await editor()
        #expect(editor.territoryID == "DEU")
        #expect(editor.price == Fixtures.money("3.99"))
        #expect(editor.chosen == ["DEU", "GBR", "JPN"])
        #expect(editor.canAdd)
        let draft = try #require(editor.draft)
        #expect(draft.prices == Fixtures.monthlyDraft.prices)
        #expect(draft.isEverywhere)
        #expect(draft.startDay == nil)
    }

    /// Apple's own prices count where 12 payments fit the country's year.
    @Test func applesPricesFillTheOtherCountries() async {
        reader.months = ["GBR": Fixtures.monthPoint("GBR", "3.99"), "JPN": Fixtures.monthPoint("JPN", "800")]
        let editor = await editor()
        #expect(editor.point(in: "GBR") == Fixtures.monthPoint("GBR", "3.99"))
        #expect(editor.point(in: "JPN") == Fixtures.monthPoint("JPN", "580"))
        #expect(reader.reads == ["points DEU", "months m-DEU-3.99 DEU-39.99", "points JPN"])
    }

    // MARK: - Apple's limits

    @Test func aPriceOutsideTheRangeSaysSo() async {
        let editor = await editor()
        editor.setPrice(Fixtures.money("2.99"))
        #expect(editor.problem == "12 payments come to 35,88 €, less than the 39,99 € for a year. Set a higher price.")
        #expect(!editor.canAdd)
        editor.setPrice(Fixtures.money("5.49"))
        #expect(editor.problem
            == "12 payments come to 65,88 €, over \(MonthlyPlanRule.highestText) times the 39,99 € for a year. Set a lower price.")
        // Return takes it to Apple's closest price that fits.
        editor.settlePrice()
        #expect(editor.price == Fixtures.money("4.99"))
        await editor.finishFilling()
        #expect(editor.problem == nil)
    }

    @Test func aPriceAppleDoesntHaveNamesTheClosest() async {
        let editor = await editor()
        editor.setPrice(Fixtures.money("4.10"))
        #expect(editor.problem == "Apple has no price of 4,10 €. The closest is 3,99 €.")
        editor.settlePrice()
        #expect(editor.price == Fixtures.money("3.99"))
    }

    @Test func atLeastOneCountry() async {
        let editor = await editor()
        editor.choose([], isEverywhere: false)
        #expect(editor.problem == "Choose at least one country.")
        // The United States can't be one.
        editor.choose(["USA", "DEU"], isEverywhere: false)
        #expect(editor.chosen == ["DEU"])
        #expect(editor.draft?.prices.keys.sorted() == ["DEU"])
        #expect(editor.draft?.isEverywhere == false)
    }

    // MARK: - One country apart

    @Test func aCountryKeepsItsOwnPrice() async {
        let editor = await editor()
        editor.setPrice(Fixtures.money("3.60"), in: "GBR")
        await editor.settlePrice(in: "GBR")
        #expect(editor.byHand["GBR"] == nil)
        editor.setPrice(Fixtures.money("3.95"), in: "GBR")
        await editor.settlePrice(in: "GBR")
        #expect(editor.byHand["GBR"] == Fixtures.money("3.99"))
        #expect(editor.draft?.prices["GBR"] == Fixtures.monthPoint("GBR", "3.99"))
        #expect(editor.draft?.setByHand == ["GBR"])
        editor.setPrice(Fixtures.money("9"), in: "GBR")
        #expect(editor.problem?.hasPrefix("United Kingdom: 12 payments come to £108.00") == true)
    }

    // MARK: - Changing what's on

    @Test func openingWhatsOnChangesNothing() async {
        let editor = await editor(Fixtures.ways(monthly: Fixtures.plan))
        #expect(!editor.isNew)
        #expect(!editor.hasChanges)
        #expect(!editor.canAdd)
        #expect(editor.draft?.prices == Fixtures.monthlyDraft.prices)
    }

    /// A price set apart today stays while the price here does.
    @Test func todaysPricesStayWhileThePriceDoes() async {
        var plan = Fixtures.plan
        plan.prices["GBR"] = Fixtures.month("GBR", "3.99")
        let editor = await editor(Fixtures.ways(monthly: plan))
        #expect(editor.point(in: "GBR") == Fixtures.monthPoint("GBR", "3.99"))
        editor.setPrice(Fixtures.money("3.49"))
        await editor.finishFilling()
        #expect(editor.point(in: "GBR") == Fixtures.monthPoint("GBR", "2.99"))
        #expect(editor.hasChanges)
    }

    @Test func aQueuedChangeOpensAsItWasSet() async {
        var queued = Fixtures.monthlyDraft
        queued.prices["JPN"] = nil
        queued.isEverywhere = false
        queued.startDay = "2027-01-15"
        let editor = await editor(Fixtures.ways(monthly: Fixtures.plan), queued: queued)
        #expect(editor.chosen == ["DEU", "GBR"])
        #expect(!editor.isEverywhere)
        #expect(editor.startDay == "2027-01-15")
        #expect(editor.draft == queued)
    }

    // MARK: - Reading

    @Test func aFailedReadCanBeTriedAgain() async {
        reader.error = AppStoreConnectError.server(statusCode: 500, code: nil, detail: nil)
        let editor = await editor()
        #expect(editor.failure != nil)
        #expect(editor.draft == nil)
        reader.error = nil
        await editor.retry()
        #expect(editor.failure == nil)
        #expect(editor.canAdd)
    }

    /// Going back to a price already worked out reads nothing again.
    @Test func eachPriceIsAskedForOnce() async {
        let editor = await editor()
        for price in ["4.49", "3.99", "4.49"] {
            editor.setPrice(Fixtures.money(price))
            await editor.finishFilling()
        }
        #expect(reader.reads.filter { $0.hasPrefix("months m-DEU-4.49") }.count == 1)
        #expect(reader.reads.filter { $0.hasPrefix("months m-DEU-3.99") }.count == 1)
    }
}
