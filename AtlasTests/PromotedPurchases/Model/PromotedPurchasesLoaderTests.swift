//
//  PromotedPurchasesLoaderTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Reading App Store Connect: the promotions with the purchase each shows,
/// the order the relationship gives, and the versions' pictures.
@MainActor
@Suite("Promoted purchases loader")
struct PromotedPurchasesLoaderTests {
    private typealias Data = PromotedTestData

    private func store() -> FakePromotedStore {
        var state = FakePromotedStore.State()
        state.promotions = [
            .init(id: "p1", owner: Data.lifetime), .init(id: "p2", owner: Data.annual), .init(id: "p3", owner: Data.monthly, isEnabled: false),
        ]
        state.versions = [Data.annual.key: [.init(id: "v1", number: 1, state: "APPROVED", pictures: [.init(id: "a", fileName: "a.png", delivery: "COMPLETE")])]]
        return FakePromotedStore(state)
    }

    @Test func promotionsNameTheirPurchaseInOrder() async throws {
        let content = try await PromotedPurchasesLoader(transport: store()).content(appID: "app1")
        #expect(content.order == [Data.lifetime, Data.annual])
        #expect(content.disabled.map(\.owner) == [Data.monthly], "Turned off ones aren't people's to see")
        #expect(content.promotion(of: Data.annual)?.review == .approved)
        #expect(content.history(of: Data.annual).livePicture?.id == "a")
        #expect(content.history(of: Data.lifetime).versions.isEmpty)
    }

    @Test func theRelationshipDecidesTheOrder() {
        let promotions = [Data.promotion(Data.annual), Data.promotion(Data.monthly), Data.promotion(Data.lifetime)]
        let sorted = PromotedPurchasesLoader.sorted(promotions, by: ["promotion.p-lifetime", "promotion.s-annual"])
        #expect(sorted.map(\.owner) == [Data.lifetime, Data.annual, Data.monthly], "One it doesn't name goes last")
    }

    @Test func anInAppPurchaseIsReadFromItsOwnPlace() {
        #expect(Data.lifetime.versionsPath.hasPrefix("/v2/inAppPurchases/p-lifetime/versions?"))
        #expect(Data.annual.versionsPath.hasPrefix("/v1/subscriptions/s-annual/versions?"))
        #expect(PromotedPurchaseOwner(key: Data.lifetime.key) == Data.lifetime)
        #expect(PromotedPurchaseOwner(key: "apps/1") == nil)
    }
}
