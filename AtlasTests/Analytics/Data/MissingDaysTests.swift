//
//  MissingDaysTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("Analytics · days missing from Apple's files")
struct MissingDaysTests {
    private func facts(_ backs: [Int], impressions: Int) -> [EngagementFact] {
        backs.map { AnalyticsTestData.fact(back: $0, impressions: impressions) }
    }

    @Test func anEmptyDayOfABusyAppIsMissing() {
        let missing = EngagementFact.missingDays(facts([0, 1, 2, 5, 6], impressions: 40))
        #expect(missing == [AnalyticsTestData.through.adding(-3), AnalyticsTestData.through.adding(-4)])
    }

    @Test func aQuietAppHasDaysWithNobody() {
        #expect(EngagementFact.missingDays(facts([0, 3, 9], impressions: 2)).isEmpty)
    }

    @Test func nothingIsMissingBeforeTheFirstDay() {
        #expect(EngagementFact.missingDays(facts([0, 1], impressions: 500)).isEmpty)
        #expect(EngagementFact.missingDays([]).isEmpty)
    }
}
