//
//  NextUpBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 97: Next up ranks what the sources found by impact, newest first
/// inside each level, keeps an id once, and words the card around it.
@Suite("Next up · ranking")
struct NextUpBuilderTests {
    private let now = Date(timeIntervalSince1970: 1_795_962_720)
    private var context: NextUpContext { NextUpContext(appID: "app", appName: "Alba", primaryLocale: "en-US", now: now) }

    private struct Fixed: NextUpSource {
        var items: [NextUpEntry]
        func entries(in _: NextUpContext) -> [NextUpEntry] { items }
    }

    private func entry(_ id: String, _ impact: NextUpImpact, daysAgo: Int) -> NextUpEntry {
        NextUpEntry(
            id: id, impact: impact, date: now.addingTimeInterval(Double(-daysAgo) * 86400), tone: .neutral, systemImage: "circle",
            title: id, why: nil, action: NextUpAction(title: "Open", style: .secondary, effect: .reviewPush), menuDetail: "Open"
        )
    }

    @Test func impactComesFirstThenTheNewest() {
        let sources: [any NextUpSource] = [
            Fixed(items: [entry("polish", .polish, daysAgo: 0), entry("reach-old", .reach, daysAgo: 9)]),
            Fixed(items: [entry("reach-new", .reach, daysAgo: 1), entry("revenue", .revenue, daysAgo: 3), entry("blocker", .blocksAppReview, daysAgo: 20)]),
        ]
        let snapshot = NextUpBuilder.build(sources, context: context)
        #expect(snapshot.entries.map(\.id) == ["blocker", "revenue", "reach-new", "reach-old", "polish"])
        #expect(snapshot.groups.map(\.title) == ["Blocks App Review", "Revenue", "Reach", "Polish"])
    }

    @Test func anIdTwoSourcesShareIsKeptOnce() {
        let sources: [any NextUpSource] = [Fixed(items: [entry("same", .reach, daysAgo: 1)]), Fixed(items: [entry("same", .polish, daysAgo: 0)])]
        let snapshot = NextUpBuilder.build(sources, context: context)
        #expect(snapshot.entries.map(\.id) == ["same"])
        #expect(snapshot.entries.first?.impact == .reach)
    }

    @Test func theSummarySaysWhenTheFirstOneBlocksAppReview() {
        let blocked = NextUpBuilder.build([Fixed(items: [entry("b", .blocksAppReview, daysAgo: 0), entry("r", .reach, daysAgo: 0)])], context: context)
        #expect(blocked.summary == "2 things for Alba · the first one blocks App Review")
        let calm = NextUpBuilder.build([Fixed(items: [entry("r", .reach, daysAgo: 0)])], context: context)
        #expect(calm.summary == "1 thing for Alba")
        #expect(calm.groups.count == 1)
    }

    @Test func theFooterNamesTheRuleAndFree() {
        #expect(NextUpSnapshot.footer == "Ordered by impact: App Review, revenue, reach, polish.")
        #expect(NextUpSnapshot.freeFooter(appName: "Alba", appCount: 5) == "On Free, Next up follows Alba. Pro follows all 5 apps.")
    }

    @Test func theMoreSourcesHookAddsItsItems() {
        let sources: [any NextUpSource] = [Fixed(items: [entry("plan.step.1", .revenue, daysAgo: 0)])]
        let snapshot = NextUpBuilder.build(sources + [Fixed(items: [entry("reach", .reach, daysAgo: 0)])], context: context)
        #expect(snapshot.entries.map(\.id) == ["plan.step.1", "reach"])
    }

    @Test func anItemReadsItsNameStateImpactAndAction() {
        var item = entry("blocker", .blocksAppReview, daysAgo: 0)
        item.title = "1.2.2 can’t be submitted"
        item.pills = [NextUpEntry.Pill(text: "4 answers", style: .warning)]
        item.action = NextUpAction(title: "Answer…", style: .tinted, effect: .submitSheet)
        #expect(item.accessibilityText == "1.2.2 can’t be submitted, 4 answers. Blocks App Review. Answer…")
    }

    @Test func theMenuOpensThePlaceNeverTheGroupedDecision() {
        #expect(NextUpEffect.acceptSuggestions(["a"]).destination(appID: "app") == .section(.overview, appID: "app"))
        #expect(NextUpEffect.submitSheet.destination(appID: "app") == .version(appID: "app"))
        #expect(NextUpEffect.open(.reviews, nil).destination(appID: "app") == .section(.reviews, appID: "app"))
        #expect(NextUpEffect.finding(.pricing(territory: nil), title: "t").destination(appID: "app") == .section(.subscriptionPricing, appID: "app"))
    }
}
