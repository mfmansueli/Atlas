//
//  NextUpBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Next up ranks what the sources found by impact, then what only has to be
/// sent, then the newest, and keeps an id once.
@Suite("Next up · ranking")
struct NextUpBuilderTests {
    private let now = Date(timeIntervalSince1970: 1_795_962_720)
    private var context: NextUpContext { NextUpContext(appID: "app", appName: "Alba", primaryLocale: "en-US", now: now) }

    private struct Fixed: NextUpSource {
        var items: [NextUpEntry]
        func entries(in _: NextUpContext) -> [NextUpEntry] { items }
    }

    private func entry(_ id: String, _ impact: NextUpImpact, daysAgo: Int, isMade: Bool = false) -> NextUpEntry {
        NextUpEntry(
            impact: impact, date: now.addingTimeInterval(Double(-daysAgo) * 86400),
            row: OverviewRowContent(id: id, tone: .neutral, lead: .symbol("circle"), title: id, action: .effect(.reviewPush)),
            menuDetail: "Open", isMade: isMade
        )
    }

    @Test func impactComesFirstThenTheNewest() {
        let sources: [any NextUpSource] = [
            Fixed(items: [entry("polish", .polish, daysAgo: 0), entry("reach-old", .reach, daysAgo: 9)]),
            Fixed(items: [entry("reach-new", .reach, daysAgo: 1), entry("revenue", .revenue, daysAgo: 3), entry("blocker", .blocksAppReview, daysAgo: 20)]),
        ]
        let snapshot = NextUpBuilder.build(sources, context: context)
        #expect(snapshot.entries.map(\.id) == ["blocker", "revenue", "reach-new", "reach-old", "polish"])
        #expect(snapshot.prefix(2).map(\.id) == ["blocker", "revenue"], "the menu bar shows the first ones")
        #expect(snapshot.count == 5)
    }

    @Test func whatOnlyHasToBeSentComesBeforeANewerIdea() {
        let ranked = NextUpBuilder.ranked([
            entry("finding", .revenue, daysAgo: 0), entry("price", .revenue, daysAgo: 6, isMade: true), entry("blocker", .blocksAppReview, daysAgo: 9),
        ])
        #expect(ranked.map(\.id) == ["blocker", "price", "finding"])
    }

    @Test func aTieKeepsTheSameOrderEveryTime() {
        let same = ["c", "a", "b"].map { entry($0, .reach, daysAgo: 1) }
        #expect(NextUpBuilder.ranked(same).map(\.id) == ["a", "b", "c"])
    }

    @Test func anIdTwoSourcesShareIsKeptOnce() {
        let sources: [any NextUpSource] = [Fixed(items: [entry("same", .reach, daysAgo: 1)]), Fixed(items: [entry("same", .polish, daysAgo: 0)])]
        let snapshot = NextUpBuilder.build(sources, context: context)
        #expect(snapshot.entries.map(\.id) == ["same"])
        #expect(snapshot.entries.first?.impact == .reach)
    }

    @Test func theMoreSourcesHookAddsItsItems() {
        let sources: [any NextUpSource] = [Fixed(items: [entry("plan.step.1", .revenue, daysAgo: 0)])]
        let snapshot = NextUpBuilder.build(sources + [Fixed(items: [entry("reach", .reach, daysAgo: 0)])], context: context)
        #expect(snapshot.entries.map(\.id) == ["plan.step.1", "reach"])
    }

    @Test func theMenuOpensThePlaceNeverTheGroupedDecision() {
        #expect(NextUpEffect.acceptSuggestions(["a"]).destination(appID: "app") == .section(.overview, appID: "app"))
        #expect(NextUpEffect.submitSheet.destination(appID: "app") == .version(appID: "app"))
        #expect(NextUpEffect.open(.reviews, nil).destination(appID: "app") == .section(.reviews, appID: "app"))
        #expect(NextUpEffect.finding(.pricing(territory: nil), title: "t").destination(appID: "app") == .section(.subscriptionPricing, appID: "app"))
    }
}
