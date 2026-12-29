//
//  OverviewLaterBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: the lower list never repeats the card or holds what
/// Apple needs, and a grow plan gives it its order.
@Suite("Overview · When you have time")
struct OverviewLaterBuilderTests {
    private typealias Support = OverviewTestSupport

    private let entries = [
        Support.entry("risk.links", .blocksAppReview), Support.entry("price", .revenue, title: "Send your US price cut"),
        Support.entry("subtitle", .reach), Support.entry("keywords", .reach), Support.entry("replies", .polish),
    ]

    @Test func itLeavesOutWhatAppleNeedsWhatsAboveAndWhatWasPutOff() {
        let content = OverviewLaterBuilder.content(
            appName: "Alba", entries: entries, plan: nil, shownAbove: ["subtitle"], isPutOff: { $0 == "replies" }
        )
        #expect(content.title == "When you have time")
        #expect(content.subtitle == "These can help Alba grow. Apple doesn’t need them.")
        #expect(content.rows.map(\.id) == ["price", "keywords"])
        #expect(content.shownCount == 3)
    }

    @Test func nothingWorthDoingIsEmpty() {
        #expect(OverviewLaterBuilder.content(appName: "Alba", entries: [entries[0]], plan: nil).isEmpty)
    }

    @Test func aPlanLeadsAndTheRestFollowsUnderShowMore() {
        let plan = Support.plan((1...4).map { Support.step($0, "Step \($0)") } + [Support.step(5, "Send your US price cut")])
        let content = OverviewLaterBuilder.content(appName: "Alba", entries: entries, plan: plan)
        #expect(content.title == "Plan to grow Alba")
        #expect(content.rows.prefix(5).map(\.id) == ["plan.s1", "plan.s2", "plan.s3", "plan.s4", "plan.s5"])
        #expect(content.rows.dropFirst(5).map(\.id) == ["subtitle", "keywords", "replies"], "the price cut is already step 5")
        #expect(content.shownCount == 5)
    }

    @Test func aDismissedPlanGivesTheListBack() {
        var plan = Support.plan([Support.step(1, "Step 1")])
        plan.isDismissed = true
        #expect(OverviewLaterBuilder.content(appName: "Alba", entries: entries, plan: plan).title == "When you have time")
        let setAside = Support.plan([Support.step(1, "Step 1", decision: .dismissed)])
        #expect(OverviewLaterBuilder.content(appName: "Alba", entries: entries, plan: setAside).title == "When you have time")
    }
}
