//
//  AnalyticsRate.swift
//  Atlas
//

import Foundation

/// One rate as every Analytics view shows it: a percentage with its range,
/// the counts when they're too few to tell, or missing with a dash.
enum AnalyticsRate: Hashable, Sendable {
    /// Apple didn't give the numbers (role, vendor number, not split that way).
    case missing
    /// The step before has fewer than 30, or the step itself fewer than 3:
    /// shown as "1 of 40", with no percentage and no ▲▼. Under 3, `upperBound`
    /// still says how high it could be.
    case tooFew(count: Int, total: Int)
    /// More in the step than in the one before: people who did the step
    /// before on an earlier day, or Apple's noise in small rows. Not a share.
    case moreThanTotal(count: Int, total: Int)
    case measured(MeasuredRate)

    var measured: MeasuredRate? {
        if case let .measured(rate) = self { return rate }
        return nil
    }

    var isTooFew: Bool {
        if case .tooFew = self { return true }
        return false
    }

    /// The plain fraction, for sorting; nil when missing or nothing to divide by.
    var fraction: Double? {
        switch self {
        case .missing: nil
        case let .tooFew(count, total), let .moreThanTotal(count, total): total > 0 ? Double(count) / Double(total) : nil
        case let .measured(rate): rate.value
        }
    }

    /// For fewer than 3: the one-sided 90% upper bound, when it says
    /// something (under 1 in 2). 0 trials of 24 downloads: under 9.1%.
    var upperBound: Double? {
        guard case let .tooFew(count, total) = self, count < AnalyticsStatistics.minimumCount, total > 0 else { return nil }
        let bound = AnalyticsStatistics.upperBound(count: count, total: total)
        return bound < 0.5 ? bound : nil
    }

    /// How sure what it says is: a measured rate's claim; Not very sure
    /// for an upper bound; nil when it says nothing.
    var howSure: HowSure? {
        if let measured { return measured.howSure }
        return upperBound == nil ? nil : .notVerySure
    }

    /// "5.4%", "1 of 40", "1.2×" (more than one each) or "—".
    var text: String {
        switch self {
        case .missing: "—"
        case let .tooFew(count, total): String(localized: "\(AnalyticsText.count(count)) of \(AnalyticsText.count(total))")
        case let .moreThanTotal(count, total): AnalyticsText.times(Double(count) / Double(max(total, 1)))
        case let .measured(rate): AnalyticsText.percent(rate.value)
        }
    }

    /// The tooltip and VoiceOver value: the counts, the range and what
    /// it's compared with.
    func detail(averageName: String? = nil, average: Double? = nil) -> String {
        switch self {
        case .missing:
            return String(localized: "Apple doesn’t give this number.")
        case let .tooFew(count, total):
            if let upperBound {
                return String(
                    localized: "Too few for a rate: \(AnalyticsText.count(count)) of \(AnalyticsText.count(total)). 90% likely \(AnalyticsText.fewerThan(upperBound)).",
                    comment: "kind:tooltip · an Analytics rate under 3, with its upper bound"
                )
            }
            return String(localized: "Too few to tell: \(AnalyticsText.count(count)) of \(AnalyticsText.count(total)). Rates this small move by chance.")
        case let .moreThanTotal(count, total):
            return String(
                localized: "More than one each: \(AnalyticsText.count(count)) against \(AnalyticsText.count(total)). The step before can come days earlier.",
                comment: "kind:tooltip · an Analytics rate over 100%, e.g. downloads today from pages opened last week"
            )
        case let .measured(rate):
            return Self.measuredDetail(rate, averageName: averageName, average: average)
        }
    }

    private static func measuredDetail(_ rate: MeasuredRate, averageName: String?, average: Double?) -> String {
        let range = String(
            localized: "\(AnalyticsText.percent(rate.value)) (\(AnalyticsText.count(rate.count)) of \(AnalyticsText.count(rate.total))). 90% likely between \(AnalyticsText.percent(rate.low)) and \(AnalyticsText.percent(rate.high))."
        )
        guard let averageName, let reference = rate.reference ?? average else { return range }
        let against = rate.reference != nil && rate.reference != average
            ? String(localized: "The rest of \(averageName): \(AnalyticsText.percent(reference)).", comment: "kind:tooltip · a row's rate against the rest of the table")
            : String(localized: "\(averageName)’s average: \(AnalyticsText.percent(reference)).")
        guard let standing = rate.standing else { return range + " " + against }
        let sure = String(localized: "How sure: \(rate.howSure.word)", comment: "kind:tooltip · Analytics rate against an average")
        return range + " " + against + " " + standing.title + ". " + sure
    }
}
