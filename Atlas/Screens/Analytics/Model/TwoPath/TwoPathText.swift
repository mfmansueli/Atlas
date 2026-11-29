//
//  TwoPathText.swift
//  Atlas
//

import Foundation

/// How the two-path funnel writes its numbers (board 95): "1 in 58",
/// "10%" or "7.7%", "Under 1 in 5".
enum TwoPathText {
    /// N of "1 in N" for a fraction, rounded; nil for nothing.
    static func oneIn(_ fraction: Double) -> Int? {
        guard fraction > 0 else { return nil }
        return max(1, Int((1 / fraction).rounded()))
    }

    /// "10%" or "7.7%": one decimal, none when it's whole.
    static func percent(_ fraction: Double) -> String {
        fraction.formatted(.percent.precision(.fractionLength(0...1)))
    }

    /// "1.7% · 1 in 58".
    static func rate(_ fraction: Double) -> String {
        guard let whole = oneIn(fraction) else { return percent(fraction) }
        return String(localized: "\(percent(fraction)) · 1 in \(AnalyticsText.count(whole))", comment: "kind:label · downloads per impression")
    }

    /// "Under 1 in 5": an upper bound, N rounded down so the words stay
    /// true.
    static func under(_ bound: Double) -> String {
        String(localized: "Under 1 in \(denominator(bound))", comment: "kind:label · an upper bound of a small rate (bound)")
    }

    /// N of "under 1 in N", rounded down to a round number.
    static func denominator(_ bound: Double) -> String {
        let whole = Int((1 / max(bound, 1e-9)).rounded(.down))
        let step = whole > 1000 ? 100 : whole > 100 ? 10 : whole > 10 ? 5 : 1
        return AnalyticsText.count(max(2, whole / step * step))
    }
}
