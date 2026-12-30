//
//  PricingViewModelWaysToPayTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Ways to Pay on Lumen Plus Annual: setting up, adding to Review & Push,
/// Undo, the assistant's ideas, and Prices by Country beside it.
@MainActor
@Suite("Pricing · Ways to Pay")
struct PricingViewModelWaysToPayTests {
    private let queue = ChangeQueue()
    private let suggestions = WaysToPaySuggestionStore()
    private let annual = SamplePricingCatalog.lumenAnnualID

    private func model(_ state: WaysToPayDebugState = .off) async throws -> (PricingViewModel, PricingProduct) {
        let model = await PricingModelFixtures.viewModel(queue: queue)
        await model.productsTask?.value
        model.waysToPay.reader = DebugWaysToPayReader(state: state)
        model.waysToPay.suggestions = suggestions
        let product = try #require(model.catalog?.product(id: annual))
        await model.loadWaysToPay(for: product)
        return (model, product)
    }

    private func change(_ way: WayToPay) -> PendingChange? {
        queue.change(id: way.changeID(subscriptionID: annual))
    }

    // MARK: - Adding

    @Test func payingMonthlyWaitsInReviewAndPush() async throws {
        let (model, product) = try await model()
        #expect(model.waysToPayState(.monthly, product: product) == .off)
        await model.editWay(.monthly, product: product)
        #expect(model.waysToPayState(.monthly, product: product) == .editing)
        await model.addWay(.monthly, product: product)

        let change = try #require(change(.monthly))
        #expect(model.waysToPayState(.monthly, product: product) == .notPushed(change))
        #expect(change.requests.first.flatMap(MonthlyPlanAvailability.init) != nil)
        #expect(model.toast?.text == "Monthly payments added. Nothing is sent yet.")
        model.undoToast()
        #expect(self.change(.monthly) == nil)
        #expect(model.waysToPayState(.monthly, product: product) == .off)
    }

    @Test func bothWaysAreTwoChanges() async throws {
        let (model, product) = try await model()
        await model.editWay(.monthly, product: product)
        await model.addWay(.monthly, product: product)
        await model.editWay(.groups, product: product)
        await model.addWay(.groups, product: product)
        #expect(change(.monthly) != nil)
        #expect(change(.groups) != nil)
        #expect(model.toast?.text == "Both are in Review & Push. Nothing is sent yet.")
    }

    /// Edit… opens what waits, and Add takes its place.
    @Test func editingWhatWaitsReplacesIt() async throws {
        let (model, product) = try await model(.live)
        await model.editWay(.groups, product: product)
        let editor = try #require(model.waysToPay.groupsEditor)
        let last = try #require(editor.steps.last)
        editor.remove(last.id)
        editor.startDay = "2027-01-15"
        await model.addWay(.groups, product: product)
        #expect(change(.groups)?.waysToPay?.groups?.steps.count == 2)

        await model.editWay(.groups, product: product)
        #expect(model.waysToPay.groupsEditor?.steps.count == 2)
        #expect(model.waysToPay.groupsEditor?.startDay == "2027-01-15")
        model.waysToPay.close(.groups)
        model.undoWay(.groups, product: product)
        #expect(model.waysToPayState(.groups, product: product) == .live)
    }

    /// New prices on their way go first, the other card in one line.
    @Test func whatChangesOnADayGoesFirst() async throws {
        let (model, product) = try await model(.scheduled)
        let ways = try #require(model.waysToPay.state(for: annual).value)
        let order = model.waysToPayOrder(ways, product: product)
        #expect(order.shown == [.groups, .monthly])
        #expect(order.isCompact(.monthly))
    }

    // MARK: - Stopping and canceling

    @Test func stopOfferingAsksThenWaits() async throws {
        let (model, product) = try await model(.live)
        await model.editWay(.monthly, product: product)
        model.waysToPay.confirmation = .stopMonthly
        model.confirmWaysToPay(.stopMonthly, product: product)
        #expect(model.waysToPay.confirmation == nil)
        #expect(!model.waysToPay.isEditing(.monthly))
        #expect(change(.monthly)?.waysToPay == .stopMonthly)
        #expect(model.toast?.text == "Monthly payments stop when you push.")
    }

    @Test func cancelTakesTheLaterPricesAway() async throws {
        let (model, product) = try await model(.scheduled)
        #expect(model.waysToPayState(.groups, product: product) == .scheduled(day: DebugWaysToPay.newPricesDay))
        model.confirmWaysToPay(.cancelGroups, product: product)
        let change = try #require(change(.groups))
        #expect(change.waysToPay == .cancelGroups)
        #expect(change.requests.allSatisfy { ScheduledPriceRemoval($0) != nil })
    }

    // MARK: - Beside Prices by Country

    /// Apple keeps one new price per country: while one waits, the other
    /// tab says to push or undo it.
    @Test func theTwoTabsHoldEachOther() async throws {
        let (model, product) = try await model()
        let brazil = try #require(model.countryRow(productID: annual, territoryID: "BRA"))
        let suggestion = try #require(brazil.suggestion)
        await model.setCountryPrice(.price(suggestion.customerPrice), productID: annual, territoryID: "BRA")
        await model.editWay(.groups, product: product)
        await model.addWay(.groups, product: product)
        #expect(change(.groups) == nil)
        #expect(model.waysToPay.stops[.groups] == "A country’s new price waits in Review & Push. Push or undo it first.")

        queue.discard(id: PriceChangeFactory.changeID(productID: annual, territoryID: "BRA"))
        await model.addWay(.groups, product: product)
        #expect(change(.groups) != nil)
        #expect(model.waysToPayWait(productID: annual) == "A change in Ways to Pay waits in Review & Push. Push or undo it first.")
        await model.setCountryPrice(.price(suggestion.customerPrice), productID: annual, territoryID: "BRA")
        #expect(queue.change(id: PriceChangeFactory.changeID(productID: annual, territoryID: "BRA")) == nil)
    }

    // MARK: - The assistant's ideas

    @Test func anIdeaShowsInItsCardUntilDecided() async throws {
        let (model, product) = try await model()
        suggestions.add(DebugWaysToPay.suggestion(.monthly, productID: annual), for: model.app.id)
        #expect(model.waysToPaySuggestionCount(productID: annual) == 1)
        let suggestion = try #require(model.waysToPaySuggestion(.monthly, productID: annual))

        await model.acceptWaysToPaySuggestion(suggestion, product: product)
        #expect(change(.monthly)?.source == .assistant(client: "Claude Code"))
        #expect(model.waysToPaySuggestion(.monthly, productID: annual) == nil)
        #expect(model.waysToPay.accepting.isEmpty)
    }

    @Test func showPricesOnlyOpensTheCard() async throws {
        let (model, product) = try await model()
        let suggestion = DebugWaysToPay.suggestion(.groups, productID: annual)
        suggestions.add(suggestion, for: model.app.id)
        await model.showWaysToPaySuggestion(suggestion, product: product)
        #expect(model.waysToPay.groupsEditor?.steps.map(\.price) == suggestion.steps.map(\.price))
        #expect(queue.changes.isEmpty)
        #expect(model.waysToPaySuggestion(.groups, productID: annual) != nil)
    }

    @Test func dismissCanBeUndone() async throws {
        let (model, _) = try await model()
        let suggestion = DebugWaysToPay.suggestion(.groups, productID: annual)
        suggestions.add(suggestion, for: model.app.id)
        model.dismissWaysToPaySuggestion(suggestion)
        #expect(model.waysToPaySuggestionCount(productID: annual) == 0)
        model.undoToast()
        #expect(model.waysToPaySuggestion(.groups, productID: annual) == suggestion)
    }

    // MARK: - Reading

    @Test func aFailedReadSaysWhy() async throws {
        let (model, product) = try await model(.failed)
        #expect(model.waysToPay.state(for: annual).value == nil)
        #expect(model.waysToPay.failure(of: annual)?.summary.hasPrefix("Ways to pay didn’t load.") == true)
        model.waysToPay.reader = DebugWaysToPayReader(state: .live)
        await model.reloadWaysToPay(for: product)
        #expect(model.waysToPayState(.groups, product: product) == .live)
    }

    /// A push or Refresh reads again, and the tab on screen notices.
    @Test func forgettingClosesWhatWasOpen() async throws {
        let (model, product) = try await model(.live)
        await model.editWay(.monthly, product: product)
        let before = model.waysToPay.generation
        model.waysToPay.forget()
        #expect(model.waysToPay.generation == before + 1)
        #expect(!model.waysToPay.isEditing(.monthly))
        #expect(model.waysToPayState(.monthly, product: product) == .reading)
    }
}
#endif
