//
//  CountComparison.swift
//  Atlas
//

import Foundation

/// A count against an earlier one (a Poisson rate test): impressions,
/// a step's people, charges, subscribers. "+200%" for 3 against 1 is
/// chance; the change is said only when the test says it's real.
struct CountComparison: Hashable, Sendable {
    var count: Int
    var previous: Int
    /// Now per day (or per unit of exposure) ÷ before; nil when before was 0.
    var ratio: Double?
    var outcome: ComparisonOutcome
    /// The test's z: negative when the count fell.
    var zScore: Double

    /// A real change: higher or lower, at least fairly sure.
    var isReal: Bool { outcome.isReal }

    var howSure: HowSure? { outcome.howSure }

    /// "+7%" or "−40%" when the change is real; nil when it could be
    /// chance, or there's nothing to divide by.
    var changeText: String? {
        guard isReal, let ratio else { return nil }
        let percent = ((ratio - 1) * 100).rounded()
        let sign = percent >= 0 ? "+" : "−"
        return "\(sign)\(Int(abs(percent)))%"
    }

    /// The change as a fraction: −0.4 for 40% fewer; nil without a ratio.
    var change: Double? { ratio.map { $0 - 1 } }
}
