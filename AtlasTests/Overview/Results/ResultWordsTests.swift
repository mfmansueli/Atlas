//
//  ResultWordsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What Results says about a new search text, and about a change it can't
/// judge yet.
@Suite("Results · words")
struct ResultWordsTests {
    private func change(_ kind: ChangeKind) -> MeasuredChange {
        MeasuredChange(id: "c", date: .now, kind: kind, title: "New subtitle", localeCodes: ["en-US"])
    }

    private func reach(_ before: Int, _ after: Int, outcome: ComparisonOutcome, smallest: SmallestChange? = SmallestChange(ratio: 1.2)) -> ChangeResult.Side {
        let reach = ChangeReach(
            before: .init(count: before * 4, days: 28), after: .init(count: after * 4, days: 28),
            comparison: CountComparison(count: after * 4, previous: before * 4, ratio: Double(after) / Double(before), outcome: outcome, zScore: 3)
        )
        return ChangeResult.Side(
            title: "Times shown in search", comparison: PeriodComparison(outcome: outcome, points: nil, zScore: 3), reach: reach, smallest: smallest,
            perWeek: reach.before.perWeek
        )
    }

    @Test func aSearchTextIsSaidByHowOftenSearchShowsTheApp() {
        let better = reach(410, 620, outcome: .higher(.sure))
        #expect(ResultWords.title(better, change: change(.searchText), verdict: .better) == "Search shows your app more often")
        #expect(ResultWords.why(better, change: change(.searchText), appName: "Alba")
            == "Shown 620 times a week in search, against 410 before the new search text.")
        let halved = reach(400, 200, outcome: .lower(.sure))
        #expect(ResultWords.title(halved, change: change(.searchText), verdict: .worse) == "Search shows your app half as often")
    }

    @Test func sameWithLittleTrafficIsntHeldSteady() {
        let quiet = reach(20, 21, outcome: .same, smallest: SmallestChange(ratio: 1.8))
        #expect(ResultWords.title(quiet, change: change(.searchText), verdict: .same) == "No clear change since the new search text")
        let busy = reach(4000, 4010, outcome: .same)
        #expect(ResultWords.title(busy, change: change(.searchText), verdict: .same) == "Search shows your app as often as before")
    }

    @Test func tooEarlySaysHowLargeAChangeWouldShow() {
        let side = reach(60, 62, outcome: .same, smallest: SmallestChange(ratio: 1.8))
        #expect(ResultWords.tooEarlyTitle(.searchText) == "Too early to judge the new search text")
        let limit = "At 60 search impressions a week, only a change of about \(AnalyticsText.times(1.8)) would show in 28 days."
        #expect(ResultWords.limit(side, stage: .impressions) == limit)
        let none = reach(1, 1, outcome: .tooFew, smallest: nil)
        #expect(ResultWords.limit(none, stage: .impressions) == "At 1 search impressions a week, 28 days are too few to tell.")
    }
}
