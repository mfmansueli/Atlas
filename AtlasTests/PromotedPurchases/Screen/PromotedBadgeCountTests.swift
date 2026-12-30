//
//  PromotedBadgeCountTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// A promoted purchase an assistant suggested counts toward Pricing until
/// the person decides; the person's own changes don't.
@MainActor
@Suite("Promoted purchases · badge")
struct PromotedBadgeCountTests {
    private typealias Data = PromotedTestData
    private typealias Builder = PromotedPurchaseChangeBuilder

    @Test func onlyWhatWaitsForThePersonCounts() {
        let changes = ChangeQueue()
        changes.upsert(Builder.add(Data.purchase(Data.annual), picture: Data.file(), appID: "app1"))
        #expect(SectionBadgeCounts.promotedCount(appID: "app1", changes: changes) == 0)
        let stop = Builder.stop(
            Data.purchase(Data.lifetime), promotionID: "p", appName: "Lumen", appID: "app1", source: .assistant(client: "Claude Code")
        )
        changes.upsert(Builder.proposed(stop, why: "Why.", layers: nil))
        #expect(SectionBadgeCounts.promotedCount(appID: "app1", changes: changes) == 1)
        #expect(SectionBadgeCounts.promotedCount(appID: "app2", changes: changes) == 0)
    }

    @Test func aPushNamesItsSteps() {
        let add = Builder.add(Data.purchase(Data.annual), picture: Data.file(), appID: "app1")
        let order = Builder.order([Data.purchase(Data.annual)], before: [], appID: "app1")
        #expect(PushStepOutline.outline(of: add.requests).map(\.title) == ["Picture", "Promotion"])
        #expect(PushStepOutline.outline(of: order.requests).map(\.title) == ["Order"])
    }
}
