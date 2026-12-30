//
//  ChangeReachTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A new name, subtitle or keywords are judged by how often search shows
/// the app, against the countries that kept the old text.
@Suite("Analytics · how often search shows the app")
struct ChangeReachTests {
    private typealias Data = AnalyticsTestData

    /// 56 days ending today: `before` a day until 28 days back, then `after`.
    private func days(_ territory: String, before: Int, after: Int, source: String = "App Store Search", viewRate: Double = 0) -> [EngagementFact] {
        (0..<56).map { back in
            let shown = back < 28 ? after : before
            return Data.fact(back: back, territory: territory, source: source, impressions: shown, views: Int(Double(shown) * viewRate))
        }
    }

    private func reach(
        _ facts: [EngagementFact], territories: Set<String> = [], elsewhere: Set<String> = []
    ) -> (reach: ChangeReach, smallest: SmallestChange?) {
        let after = AnalyticsPeriod(ending: Data.through, length: 28)
        return ChangeReach.make(
            AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal", engagement: facts), source: "App Store Search",
            territories: territories, elsewhere: elsewhere, periods: (before: after.previous, after: after)
        )
    }

    @Test func shownHalfAsOftenIsAFall() {
        let (reach, _) = reach(days("US", before: 60, after: 30))
        #expect(reach.before.perWeek == 420)
        #expect(reach.after.perWeek == 210)
        #expect(reach.comparison.outcome.isLower)
        #expect(!reach.isAgainstElsewhere)
        #expect(reach.text == "420 → 210 a week")
    }

    /// More people see it and a smaller share opens it: the text worked.
    @Test func aLowerShareOfMorePeopleIsntAFall() {
        let (reach, _) = reach(days("US", before: 40, after: 80, viewRate: 0.05))
        #expect(reach.comparison.outcome.isHigher)
    }

    @Test func aSeasonThatMovedEveryCountryIsntPutDownToTheText() {
        let facts = days("US", before: 40, after: 60) + days("JP", before: 400, after: 600)
        let (alone, _) = reach(facts, territories: ["US"])
        #expect(alone.comparison.outcome.isHigher)
        let (against, _) = reach(facts, territories: ["US"], elsewhere: ["JP"])
        #expect(against.isAgainstElsewhere)
        #expect(against.comparison.outcome == .same)
        // Numbers as this Mac writes them ("2,800", or "2.800" in pt-BR).
        #expect(against.elsewhere?.text == "\(AnalyticsText.count(2800)) → \(AnalyticsText.count(4200)) a week")
    }

    @Test func aFewPeopleElsewhereDontCorrectAnything() {
        let facts = days("US", before: 400, after: 800) + days("JP", before: 4, after: 4)
        let (reach, _) = reach(facts, territories: ["US"], elsewhere: ["JP"])
        #expect(reach.elsewhere != nil)
        #expect(!reach.isAgainstElsewhere)
        #expect(reach.comparison.outcome.isHigher)
    }

    @Test func aFewPercentIsntAResultHoweverSureTheTestIs() {
        let (reach, _) = reach(days("US", before: 100_000, after: 104_000))
        #expect(reach.comparison.outcome == .same)
    }

    @Test func daysMissingFromAppleArentDaysWithNobody() {
        let facts = days("US", before: 60, after: 60).filter { !(3...12).contains(Data.through.number - $0.day.number) }
        let (reach, _) = reach(facts)
        #expect(reach.after.days == 18)
        #expect(reach.after.perWeek == 420)
        #expect(reach.comparison.outcome == .same)
    }

    @Test func underOnceAWeekIsSaidInWords() {
        #expect(ChangeReach.Shown(count: 2, days: 28).text == "under 1")
        #expect(ChangeReach.Shown(count: 0, days: 28).text == "0")
    }
}
