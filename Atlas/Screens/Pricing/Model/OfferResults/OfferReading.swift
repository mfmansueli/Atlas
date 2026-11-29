//
//  OfferReading.swift
//  Atlas
//

import Foundation

/// One number of Results (README-DS §18.7): after a change, against before
/// it when there's a before to compare with. Under 10 events (or 30 in the
/// total) it's too few: a bound ("Under 1 in 10"), never "0%". With
/// enough, Analytics' two-rate test says better, worse or the same, and how
/// sure; a zero side is tested exactly (`compareAllowingFew`).
struct OfferReading: Hashable, Sendable {
    /// Fewer events than this is too few for a rate.
    static let minimumEvents = 10
    /// A total under this is too few too.
    static let minimumTotal = 30

    var after: OfferFraction
    /// Nil when there's nothing to compare with (no offer before).
    var before: OfferFraction?

    var isTooFew: Bool {
        Self.isTooFew(after)
    }

    /// The test against before; nil when too few or nothing to compare.
    var comparison: PeriodComparison? {
        guard !isTooFew, let before, before.total >= Self.minimumTotal else { return nil }
        return AnalyticsStatistics.compareAllowingFew(
            count: after.count, total: after.total, previousCount: before.count, previousTotal: before.total, minimumTotal: Self.minimumTotal
        )
    }

    /// Too few, or what the test says; nil with nothing to compare with.
    var verdict: Verdict? {
        if isTooFew { return .tooFew }
        guard let comparison else { return nil }
        return switch comparison.outcome {
        case .tooFew: .tooFew
        case .same: .same
        case .higher: .better
        case .lower: .worse
        }
    }

    /// How sure the reading is: Not very sure when too few; the test's
    /// claim against before; else how tight the rate's own range is.
    var howSure: HowSure? {
        if isTooFew { return .notVerySure }
        if let comparison { return comparison.outcome.howSure ?? .notVerySure }
        guard after.total > 0 else { return nil }
        return AnalyticsStatistics.measuredRate(count: min(after.count, after.total), total: after.total).precision
    }

    /// Whether it says something at least Fairly sure.
    var isAnswered: Bool {
        !isTooFew && (howSure ?? .notVerySure) >= .fairlySure
    }

    // MARK: - Words

    /// The after side as Results shows it.
    var valueText: String { Self.text(after) }

    /// Words, not a number: a bound or "3 of 40", which take Title 2.
    var valueIsWords: Bool { isTooFew && after.total > 0 }

    /// "13.2%"; under 10 events a bound ("Under 1 in 10"), or "3 of 6"
    /// when the bound says nothing; "—" without a total.
    static func text(_ fraction: OfferFraction) -> String {
        guard let value = fraction.value else { return "—" }
        guard isTooFew(fraction) else { return AnalyticsText.percent(value) }
        if let bound = bound(fraction) { return OfferResultsText.under(bound) }
        return fraction.ofText
    }

    /// The 90% upper bound of a small count, when it says something (under
    /// 1 in 2): 0 of 24 is under 9.1%.
    static func bound(_ fraction: OfferFraction) -> Double? {
        guard fraction.total > 0, fraction.count < fraction.total else { return nil }
        let bound = AnalyticsStatistics.upperBound(count: max(fraction.count, 0), total: fraction.total)
        return bound < 0.5 ? bound : nil
    }

    static func isTooFew(_ fraction: OfferFraction) -> Bool {
        fraction.count < minimumEvents || fraction.total < minimumTotal
    }
}
