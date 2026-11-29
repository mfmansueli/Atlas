//
//  MeasuredRate.swift
//  Atlas
//

import Foundation

/// A rate with enough behind it to show as a percentage: its 90% range
/// (Wilson interval), how it stands against what it's compared with, and
/// how sure that claim is.
struct MeasuredRate: Hashable, Sendable {
    var count: Int
    var total: Int
    /// `count ÷ total`, 0…1.
    var value: Double
    var low: Double
    var high: Double
    /// nil when there was nothing to compare with.
    var standing: RateStanding?
    /// The precision of the range, 1…3: three when the range is within ±12%
    /// of the rate, two within ±30%, one otherwise. It says how tight the
    /// number is, not how sure a claim about it is: `howSure` does.
    var bars: Int
    /// What `standing` was measured against: the app's average, or the
    /// rest of the table without this row.
    var reference: Double?
    /// The test's z behind `standing`.
    var standingScore: Double?
    /// How sure `standing` is, after the table's rows were tested together
    /// (Benjamini–Hochberg); nil without a standing.
    var standingSureness: HowSure?

    /// How sure what the rate says is: its standing when it has one (a
    /// difference that could be chance is Not very sure), else how tight
    /// its range is.
    var howSure: HowSure {
        standingSureness ?? precision
    }

    /// `bars` in the fixed words.
    var precision: HowSure {
        HowSure(rawValue: min(max(bars, 1), 3)) ?? .notVerySure
    }

    /// Sets the standing from a test: `score` its z (positive when the rate
    /// is higher), `probability` the two-sided probability once adjusted
    /// for the rows tested with it (nil: the score's own).
    mutating func judge(score: Double, reference: Double, probability: Double? = nil) {
        self.reference = reference
        standingScore = score
        let adjusted = probability.map { AnalyticsStatistics.zScore(twoSidedP: $0, sign: score) } ?? score
        if let confidence = AnalyticsStatistics.confidence(score: adjusted) {
            standing = score > 0 ? .better : .worse
            standingSureness = confidence.howSure
        } else {
            standing = .same
            standingSureness = .notVerySure
        }
    }
}
