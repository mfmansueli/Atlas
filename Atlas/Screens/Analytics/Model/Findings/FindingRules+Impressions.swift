//
//  FindingRules+Impressions.swift
//  Atlas
//

import Foundation

/// Impressions that fell, source by source: the last week against the
/// four weeks before it (the same weekdays on both sides), with a test
/// widened by how much the days vary, so a quiet Sunday isn't a finding.
extension FindingRules {
    /// The days compared: the newest week Apple has finished…
    static let impressionDays = 7
    /// …against this many days before it, four of each weekday.
    static let impressionBaselineDays = 28
    /// A fall at least this large is worth saying, once the test says it's real.
    static let impressionFall = 0.2
    /// A source needs this many impressions a week before to be watched.
    static let impressionMinimumWeekly = 50
    /// Sources with a finding each, at most.
    static let impressionSourceLimit = 2

    static func impressionFindings(_ dataset: AnalyticsDataset, now: Date) -> [AnalyticsFinding] {
        guard dataset.hasEngagement, let through = dataset.settledThrough, let first = dataset.firstDay else { return [] }
        let recent = AnalyticsPeriod(ending: through, length: impressionDays)
        let baseline = AnalyticsPeriod(ending: recent.first.adding(-1), length: impressionBaselineDays)
        guard baseline.first >= first else { return [] }
        // A day whose file never came would read as a fall.
        let missing = dataset.missingEngagementDays
        guard missing.isDisjoint(with: recent.days) else { return [] }
        let falls = impressionFalls(dataset.engagement, recent: recent, baseline: baseline, missing: missing)
        return falls.sorted { $0.lost > $1.lost }.prefix(impressionSourceLimit).map { fall in
            impressionFinding(fall.source, comparison: fall.comparison, recent: recent, now: now)
        }
    }

    /// Each source's impressions in `recent` against `baseline`, kept when
    /// they surely fell by at least `impressionFall`.
    static func impressionFalls(
        _ facts: [EngagementFact], recent: AnalyticsPeriod, baseline: AnalyticsPeriod, missing: Set<AnalyticsDay> = []
    ) -> [(source: String, comparison: CountComparison, lost: Double)] {
        var daily: [String: [Int: Int]] = [:]
        for fact in facts where fact.day >= baseline.first && fact.day <= recent.last {
            daily[fact.source, default: [:]][fact.day.number, default: 0] += fact.impressions
        }
        let baselineDays = baseline.days.filter { !missing.contains($0) }
        guard !baselineDays.isEmpty else { return [] }
        let weeks = Double(baselineDays.count) / Double(recent.length)
        return daily.compactMap { source, days in
            let before = baselineDays.map { days[$0.number] ?? 0 }
            let now = recent.days.reduce(0) { $0 + (days[$1.number] ?? 0) }
            let total = before.reduce(0, +)
            guard Double(total) / weeks >= Double(impressionMinimumWeekly) else { return nil }
            let comparison = AnalyticsStatistics.compareCounts(
                now, exposure: Double(recent.length), previous: total, previousExposure: Double(baselineDays.count),
                dispersion: AnalyticsStatistics.dispersion(of: before)
            )
            guard comparison.outcome.isLower, let change = comparison.change, change <= -impressionFall else { return nil }
            return (source, comparison, Double(total) / weeks - Double(now))
        }
    }

    private static func impressionFinding(_ source: String, comparison: CountComparison, recent: AnalyticsPeriod, now: Date) -> AnalyticsFinding {
        let weeks = Double(impressionBaselineDays) / Double(impressionDays)
        let weekly = AnalyticsText.count(Int((Double(comparison.previous) / weeks).rounded()))
        let thisWeek = AnalyticsText.count(comparison.count)
        let fall = AnalyticsText.wholePercent(-(comparison.change ?? 0))
        let day = AnalyticsText.day(recent.first.adding(-1).date)
        let name = impressionSourceName(source)
        let isSearch = source.lowercased().contains("search")
        return AnalyticsFinding(
            id: "impressions.\(source)", source: .builtIn,
            title: String(localized: "\(name) impressions fell \(fall) after \(day)", comment: "kind:suggestion-title"),
            why: isSearch
                ? String(
                    localized: "\(thisWeek) against \(weekly) a week. Search ranks the name, subtitle and keywords.",
                    comment: "kind:description · why search impressions fell"
                )
                : String(
                    localized: "\(thisWeek) against \(weekly) a week. Check what was pushed around then.",
                    comment: "kind:description · why impressions from a source fell"
                ),
            numbers: [
                FindingNumber(label: String(
                    localized: "7 days to \(AnalyticsText.day(recent.last.date))", comment: "kind:label · a finding's number, the newest complete week"
                ), value: thisWeek),
                FindingNumber(label: String(localized: "A week, 4 weeks before", comment: "kind:label · a finding's number"), value: weekly),
                FindingNumber(label: String(localized: "Difference", comment: "kind:label · a finding's number"), value: "−\(fall)"),
            ],
            sureness: comparison.howSure ?? .notVerySure,
            surenessDetail: String(
                localized: """
                \(thisWeek) impressions in the newest 7 complete days against \(AnalyticsText.count(comparison.previous)) in the 28 \
                before, the same weekdays. Tested against how much the days vary.
                """,
                comment: "kind:tooltip · how sure impressions fell"
            ),
            action: isSearch ? .storePage(locale: nil) : .changes, secondAction: isSearch ? .changes : nil,
            date: now, signal: comparison.ratio
        )
    }

    /// "Search", "Browse": Apple's source names, shorter for a title.
    static func impressionSourceName(_ source: String) -> String {
        switch source.lowercased() {
        case "app store search": String(localized: "Search", comment: "kind:label · an App Store source in a finding's title")
        case "app store browse": String(localized: "Browse", comment: "kind:label · an App Store source in a finding's title")
        case "app referrer": String(localized: "App link", comment: "kind:label · an App Store source in a finding's title")
        case "web referrer": String(localized: "Web link", comment: "kind:label · an App Store source in a finding's title")
        default: source
        }
    }
}
