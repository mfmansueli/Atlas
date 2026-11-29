//
//  MixComparison.swift
//  Atlas
//

import Foundation

/// A rate against what it would be at the reference's rate for each part
/// of its mix: downloads per impression, source by source, so a territory
/// that sees more of the app in browse (where few download) isn't called
/// worse for it.
struct MixComparison: Hashable, Sendable {
    /// Counted, over the parts the reference has.
    var count: Int
    var total: Int
    /// What the reference's rates give for the same mix.
    var expected: Double
    var comparison: PeriodComparison

    /// The rate itself.
    var rate: AnalyticsRate {
        AnalyticsStatistics.rate(count: count, total: total)
    }

    /// The reference's rate for the same mix, 0…1.
    var expectedFraction: Double? {
        total > 0 ? expected / Double(total) : nil
    }

    /// How many more there would have been at the reference's rates:
    /// what fixing it is worth. Negative when it does better.
    var lost: Double { expected - Double(count) }
}
