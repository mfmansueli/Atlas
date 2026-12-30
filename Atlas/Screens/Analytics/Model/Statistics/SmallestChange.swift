//
//  SmallestChange.swift
//  Atlas
//

import Foundation

/// The smallest change a comparison could show with the traffic there is:
/// one it would find 8 times out of 10, at the 90% level the verdicts use.
/// Anything smaller stays "could be chance", so a quiet result isn't
/// proof that nothing changed.
struct SmallestChange: Hashable, Sendable {
    /// Now ÷ before: 1.8 for 80% more.
    var ratio: Double

    /// From here on a change is said as times, not a percentage.
    static let timesFrom = 1.5

    /// "a change of about 30%" or "a change of about 1.8×".
    var text: String {
        ratio >= Self.timesFrom
            ? String(localized: "a change of about \(AnalyticsText.times(ratio))", comment: "kind:other · Results, the smallest change that could be seen")
            : String(
                localized: "a change of about \(AnalyticsText.wholePercent(ratio - 1))",
                comment: "kind:other · Results, the smallest change that could be seen"
            )
    }

    /// Too large for "about the same" to mean much.
    var isLarge: Bool { ratio >= Self.timesFrom }
}
