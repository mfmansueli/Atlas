//
//  PricingViewModelSubscriptionLevelsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Order of Plans in Pricing: queued as one change, shown on the cards and
/// the Details tab, and taken back with Undo.
@MainActor
@Suite("PricingViewModel · levels")
struct PricingViewModelSubscriptionLevelsTests {
    private let queue = ChangeQueue()
    private let monthly = SamplePricingCatalog.lumenMonthlyID
    private let annual = SamplePricingCatalog.lumenAnnualID

    private func opened() async throws -> (model: PricingViewModel, levels: SubscriptionLevels) {
        let model = await PricingModelFixtures.viewModel(queue: queue)
        await model.productsTask?.value
        try model.openLevels(of: PricingModelFixtures.annual())
        return try (model, #require(model.shownLevels))
    }

    @Test func theOrderIsOneChangeAndShowsNotPushed() async throws {
        let (model, levels) = try await opened()
        #expect(levels.plans.map(\.level) == [1, 1])
        model.queueLevels([annual: 1, monthly: 2], of: levels)

        #expect(model.levelsGroupID == nil, "The sheet closes")
        let change = try #require(queue.changes.first)
        #expect(queue.changes.count == 1)
        #expect(change.requests.map(\.path) == ["/v1/subscriptions/\(monthly)"])
        let product = try #require(model.catalog?.product(id: monthly))
        let card = try #require(model.card(for: product))
        #expect(card.levelText == "Level 2")
        #expect(card.hasQueuedLevel)
        #expect(card.captionText == "Subscription · 1 month · Level 2 · lumen.plus.monthly")
        let row = try #require(model.productDetails(for: product).rows.first { $0.kind == .level })
        #expect(try row.value == "Level 2 · below \(PricingModelFixtures.annual().name)")
        #expect(row.isNotPushed)
        let other = try #require(model.productDetails(for: PricingModelFixtures.annual()).rows.first { $0.kind == .level })
        #expect(!other.isNotPushed)

        model.undoToast()
        #expect(queue.changes.isEmpty)
    }

    @Test func puttingEveryPlanBackTakesTheChangeAway() async throws {
        let (model, levels) = try await opened()
        model.queueLevels([annual: 1, monthly: 2], of: levels)
        try model.openLevels(of: PricingModelFixtures.annual())
        let again = try #require(model.shownLevels)
        #expect(again.plan(id: monthly)?.level == 2)
        model.queueLevels([annual: 1, monthly: 1], of: again)
        #expect(queue.changes.isEmpty)
        model.undoToast()
        #expect(queue.changes.count == 1, "Undo puts the earlier order back")
    }

    @Test func keepMyPricesLeavesTheOrder() async throws {
        let (model, levels) = try await opened()
        model.queueLevels([annual: 1, monthly: 2], of: levels)
        #expect(model.pendingPriceChangeCount == 0)
        model.confirmKeepPrices()
        #expect(queue.changes.count == 1)
    }

    @Test func aNewPlanStartsBesideTheLowestAndTakesItsLevelAlong() async throws {
        let (model, levels) = try await opened()
        model.queueLevels([annual: 1, monthly: 2], of: levels)
        var new = model.newSubscriptionDefaults()
        #expect(new.groupLevel == 2)
        new.description = "Every prompt and theme"
        new.price = Decimal(string: "4.99")
        new.productID = "lumen.plus.weekly"
        new.priceChoice = .equalized
        new.groupLevel = 4
        #expect(model.problems(for: new) == [.levelOutOfRange(last: 3)])
        new.groupLevel = 3
        #expect(model.problems(for: new).isEmpty)
        model.queueNewSubscription(new)

        try model.openLevels(of: PricingModelFixtures.annual())
        let all = try #require(model.shownLevels)
        let plan = try #require(all.plans.last)
        #expect(plan.isNew && plan.level == 3)
        model.queueLevels([annual: 1, monthly: 2, plan.id: 1], of: all)
        let change = try #require(queue.change(id: plan.id))
        #expect(NewSubscriptionChangeBuilder.placement(of: change)?.level == 1)
        #expect(change.creation?.fields.first { $0.id == "level" }?.newValue == "Level 1")
        #expect(queue.changes.count == 2, "Its level is in its own change")
    }

    @Test func inAppPurchasesHaveNoLevel() async throws {
        let model = await PricingModelFixtures.viewModel(queue: queue)
        let lifetime = try #require(model.catalog?.product(id: SamplePricingCatalog.lumenLifetimeID))
        #expect(model.subscriptionLevels(containing: lifetime) == nil)
        #expect(!model.productDetails(for: lifetime).rows.contains { $0.kind == .level })
    }
}
#endif
