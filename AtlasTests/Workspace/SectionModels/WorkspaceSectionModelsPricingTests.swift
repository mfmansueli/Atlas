//
//  WorkspaceSectionModelsPricingTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Pricing's count follows Review & Push while another section shows, so
/// opening Pricing never changes it.
@MainActor
@Suite("WorkspaceSectionModels · Pricing's count")
struct WorkspaceSectionModelsPricingTests {
    private typealias Fixtures = PricingModelFixtures

    @Test func aPriceQueuedElsewhereChangesTheCountBeforePricingOpens() async throws {
        let queue = ChangeQueue()
        let pricing = await Fixtures.viewModel(queue: queue)
        await pricing.productsTask?.value
        let models = WorkspaceSectionModels()
        models.models(for: Fixtures.appID).pricing = pricing
        let summaries = AppSummaryStore(services: .debug)
        models.pricingQueueDidChange(summaries: summaries, refreshCount: 0, isPushing: false)
        let before = try #require(summaries.pricingSuggestionCounts[Fixtures.appID])
        #expect(before == pricing.openPriceSuggestionCount)

        // Every price of one product waits in Review & Push: that product
        // has nothing left to suggest.
        let other = try await Fixtures.matrix(queue: queue, follows: true)
        #expect(other.pendingCount > 0)
        models.pricingQueueDidChange(summaries: summaries, refreshCount: 0, isPushing: false)
        #expect(summaries.pricingSuggestionCounts[Fixtures.appID] == before - 1)

        queue.discardAll { _ in true }
        models.pricingQueueDidChange(summaries: summaries, refreshCount: 0, isPushing: false)
        #expect(summaries.pricingSuggestionCounts[Fixtures.appID] == before)
    }

    @Test func aPushDoesNotBringBackTheCountOfTheOldPrices() async throws {
        let queue = ChangeQueue()
        let pricing = await Fixtures.viewModel(queue: queue)
        await pricing.productsTask?.value
        let models = WorkspaceSectionModels()
        let kept = models.models(for: Fixtures.appID)
        kept.pricing = pricing
        kept.didLoad(.subscriptionPricing, refreshCount: 0)
        let summaries = AppSummaryStore(services: .debug)
        _ = try await Fixtures.matrix(queue: queue, follows: true)
        models.pricingQueueDidChange(summaries: summaries, refreshCount: 0, isPushing: false)
        let waiting = try #require(summaries.pricingSuggestionCounts[Fixtures.appID])

        // The push takes each price out of the queue as Apple accepts it.
        queue.discardAll { _ in true }
        models.pricingQueueDidChange(summaries: summaries, refreshCount: 0, isPushing: true)
        #expect(summaries.pricingSuggestionCounts[Fixtures.appID] == waiting)

        // Then Refresh forgets the number until the new prices are read.
        summaries.invalidateAll()
        models.pricingQueueDidChange(summaries: summaries, refreshCount: 1, isPushing: false)
        #expect(summaries.pricingSuggestionCounts.isEmpty)
    }

    @Test func pricesNotReadYetSayNoCount() {
        let models = WorkspaceSectionModels()
        models.models(for: Fixtures.appID).pricing = PricingViewModel(
            app: Fixtures.app, services: SamplePricingServices(), queue: ChangeQueue(), modes: PricingModeStore(defaults: nil), commission: Fixtures.commission
        )
        let summaries = AppSummaryStore(services: .debug)
        models.pricingQueueDidChange(summaries: summaries, refreshCount: 0, isPushing: false)
        #expect(summaries.pricingSuggestionCounts.isEmpty)
    }
}
#endif
