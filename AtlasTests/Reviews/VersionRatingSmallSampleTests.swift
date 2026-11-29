//
//  VersionRatingSmallSampleTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A version's rating against the ones before, read on Student's t so ten
/// reviews a side aren't called "sure" on a gap the normal curve would
/// pass; reviews without a version aren't "earlier".
@Suite("Reviews · version rating on a small sample")
struct VersionRatingSmallSampleTests {
    private func reviews(_ ratings: [Int], version: String?, prefix: String) -> [AppReview] {
        ratings.enumerated().map { index, rating in
            AppReview(
                id: "\(prefix)\(index)", territory: "US", rating: rating, title: "", body: "", nickname: "",
                date: Date(timeIntervalSince1970: 1_790_000_000 + Double(index) * 3600), version: version
            )
        }
    }

    @Test func studentsTIsWiderThanTheNormalCurve() {
        #expect(abs(StudentTQuantile.value(matching: 2.576, freedom: 9) - 3.25) < 0.02)
        #expect(abs(StudentTQuantile.value(matching: 1.645, freedom: 9) - 1.833) < 0.01)
        #expect(abs(StudentTQuantile.value(matching: 2.576, freedom: 30) - 2.750) < 0.01)
        #expect(StudentTQuantile.value(matching: 2.576, freedom: .infinity) == 2.576)
    }

    @Test func welchFreedomIsBetweenTheSmallerSampleAndBoth() {
        let equal = StudentTQuantile.welchFreedom(variance: 1, count: 10, otherVariance: 1, otherCount: 10)
        #expect(abs(equal - 18) < 1e-9)
        let lopsided = StudentTQuantile.welchFreedom(variance: 4, count: 10, otherVariance: 0.1, otherCount: 200)
        #expect(lopsided >= 9 && lopsided < 10, "close to the noisier sample's 9")
    }

    /// t = 2.70 at about 12 degrees: past the normal 2.58, short of t's 3.04.
    @Test func aModestGapOnTenReviewsIsOnlyFairlySure() {
        let sample = [5, 5, 5, 5, 5, 5, 4, 4, 4, 4]
        let earlier = [2, 2, 2, 3, 4, 4, 4, 4, 5, 5]
        #expect(VersionRatingComparison.outcome(sample, against: earlier) == .higher(.fairlySure))
    }

    @Test func aClearGapIsStillSure() {
        #expect(VersionRatingComparison.outcome(Array(repeating: 1, count: 12) + [2, 2, 3], against: Array(repeating: 5, count: 15) + [4, 4, 3])
            == .lower(.sure))
    }

    @Test func reviewsWithoutAVersionArentEarlier() throws {
        let current = reviews(Array(repeating: 4, count: 10), version: "1.4", prefix: "c")
        let earlier = reviews(Array(repeating: 5, count: 10), version: "1.3", prefix: "e")
        let untagged = reviews(Array(repeating: 1, count: 30), version: nil, prefix: "u")
        let comparison = try #require(VersionRatingComparison.make(reviews: current + earlier + untagged, version: "1.4"))
        #expect(comparison.earlierCount == 10)
        #expect(comparison.earlierAverage == 5)
        #expect(VersionRatingComparison.make(reviews: current + untagged, version: "1.4") == nil, "nothing tagged before 1.4")
    }
}
