//
//  SmallestChangeTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("Analytics · the smallest change that could be seen")
struct SmallestChangeTests {
    /// 24 downloads in 240 page views, before and after: only close to
    /// twice as many would show.
    @Test func aSmallAppSeesOnlyLargeChanges() throws {
        let smallest = try #require(AnalyticsStatistics.smallestChange(share: 0.1, previousTotal: 240, total: 240))
        #expect((1.7...1.95).contains(smallest.ratio))
        #expect(smallest.isLarge)
        #expect(smallest.text.contains("×"))
    }

    @Test func moreTrafficSeesSmallerChanges() throws {
        let small = try #require(AnalyticsStatistics.smallestChange(share: 0.1, previousTotal: 1000, total: 1000))
        let large = try #require(AnalyticsStatistics.smallestChange(share: 0.1, previousTotal: 100_000, total: 100_000))
        #expect(large.ratio < small.ratio)
        #expect(!large.isLarge)
        #expect(large.text.contains("%"))
    }

    @Test func tooFewPeopleHaveNoAnswer() {
        #expect(AnalyticsStatistics.smallestChange(share: 0.1, previousTotal: 5, total: 5) == nil)
        #expect(AnalyticsStatistics.smallestCountChange(previous: 0, expected: 10) == nil)
    }

    @Test func aCountIsNeverSaidFinerThanTheLeastThatMatters() throws {
        let smallest = try #require(AnalyticsStatistics.smallestCountChange(previous: 1_000_000, expected: 1_000_000, minimum: ChangeReach.minimumChange))
        #expect(smallest.ratio >= 1.1)
    }

    @Test func daysThatVaryMoreNeedALargerChange() throws {
        let steady = try #require(AnalyticsStatistics.smallestCountChange(previous: 400, expected: 400))
        let uneven = try #require(AnalyticsStatistics.smallestCountChange(previous: 400, expected: 400, dispersion: 6))
        #expect(uneven.ratio > steady.ratio)
    }

    @Test func spreadIsMeasuredInsideEachPeriod() {
        // A jump between the periods isn't noise.
        #expect(AnalyticsStatistics.dispersion(within: [[10, 10, 10], [40, 40, 40]]) == 1)
        #expect(AnalyticsStatistics.dispersion(within: [[2, 40, 3, 55]]) > 10)
    }
}
