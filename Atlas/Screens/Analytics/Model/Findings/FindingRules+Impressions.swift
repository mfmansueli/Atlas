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

    static func impressionFindings(_ dataset: AnalyticsDataset, context: AnalyticsContext = .empty, now: Date) -> [AnalyticsFinding] {
        guard dataset.hasEngagement, let through = dataset.settledThrough, let first = dataset.firstDay else { return [] }
        let recent = AnalyticsPeriod(ending: through, length: impressionDays)
        let baseline = AnalyticsPeriod(ending: recent.first.adding(-1), length: impressionBaselineDays)
        guard baseline.first >= first else { return [] }
        // A day whose file never came would read as a fall.
        let missing = dataset.missingEngagementDays
        guard missing.isDisjoint(with: recent.days) else { return [] }
        let days = baseline.days.filter { !missing.contains($0) }
        guard !days.isEmpty else { return [] }
        let facts = dataset.engagement.filter { $0.day >= baseline.first && $0.day <= recent.last }
        let falls = impressionFalls(facts, recent: recent, baseline: days)
        return falls.sorted { $0.fall.lost > $1.fall.lost }.prefix(impressionSourceLimit).map { found in
            impressionFinding(
                found, origin: .ofImpressions(from: found.source, in: facts, recent: recent, baseline: days), recent: recent,
                downloadRate: downloadsPerImpression(of: found.source, in: facts, on: baseline), context: context, now: now
            )
        }
    }

    /// Each source's impressions in `recent` against the days of `baseline`,
    /// kept when they surely fell by at least `impressionFall`.
    static func impressionFalls(
        _ facts: [EngagementFact], recent: AnalyticsPeriod, baseline: [AnalyticsDay]
    ) -> [(source: String, fall: ImpressionFall)] {
        var daily: [String: [Int: Int]] = [:]
        for fact in facts {
            daily[fact.source, default: [:]][fact.day.number, default: 0] += fact.impressions
        }
        return daily.compactMap { source, days in
            let fall = ImpressionFall(days, recent: recent, baseline: baseline)
            guard fall.weeklyBefore >= Double(impressionMinimumWeekly), fall.isWorthSaying else { return nil }
            return (source, fall)
        }
    }

    /// What `source`'s impressions brought before they fell; nil with too few
    /// for a rate.
    private static func downloadsPerImpression(of source: String, in facts: [EngagementFact], on baseline: AnalyticsPeriod) -> Double? {
        let before = facts.filter { $0.source == source && baseline.contains($0.day) }
        return AnalyticsStatistics.rate(
            count: before.reduce(0) { $0 + $1.downloads }, total: before.reduce(0) { $0 + $1.impressions }
        ).measured?.value
    }

    private static func impressionFinding(
        _ found: (source: String, fall: ImpressionFall), origin: FallOrigin?, recent: AnalyticsPeriod, downloadRate: Double?,
        context: AnalyticsContext, now: Date
    ) -> AnalyticsFinding {
        let (source, fall) = found
        let comparison = fall.comparison
        let weekly = AnalyticsText.count(Int(fall.weeklyBefore.rounded()))
        let thisWeek = AnalyticsText.count(comparison.count)
        let part = AnalyticsText.wholePercent(-(comparison.change ?? 0))
        let day = AnalyticsText.day(recent.first.adding(-1).date)
        let name = impressionSourceName(source)
        let isSearch = source.lowercased().contains("search")
        var numbers = [
            FindingNumber(label: String(
                localized: "7 days to \(AnalyticsText.day(recent.last.date))", comment: "kind:label · a finding's number, the newest complete week"
            ), value: thisWeek),
            FindingNumber(label: String(localized: "A week, 4 weeks before", comment: "kind:label · a finding's number"), value: weekly),
            FindingNumber(label: String(localized: "Difference", comment: "kind:label · a finding's number"), value: "−\(part)"),
        ]
        if let origin {
            numbers.append(FindingNumber(
                label: String(localized: "\(origin.place.countryName), a week", comment: "kind:label · a finding's number: one country's impressions"),
                value: AnalyticsText.count(Int(origin.now.rounded())),
                note: String(
                    localized: "\(AnalyticsText.count(Int(origin.before.rounded()))) before", comment: "kind:label · the same number in the days before"
                )
            ))
        }
        let locale = origin.flatMap { context.locale(for: $0.place.territory)?.code }
        return AnalyticsFinding(
            id: "impressions.\(source)", source: .builtIn,
            title: String(localized: "\(name) impressions fell \(part) after \(day)", comment: "kind:suggestion-title"),
            why: origin.map { impressionOriginWhy($0, isSearch: isSearch) } ?? (isSearch
                ? String(
                    localized: "\(thisWeek) against \(weekly) a week. Search ranks the name, subtitle and keywords.",
                    comment: "kind:description · why search impressions fell"
                )
                : String(
                    localized: "\(thisWeek) against \(weekly) a week. Check what was pushed around then.",
                    comment: "kind:description · why impressions from a source fell"
                )),
            numbers: numbers,
            sureness: comparison.howSure ?? .notVerySure,
            surenessDetail: String(
                localized: """
                \(thisWeek) impressions in the newest 7 complete days against \(AnalyticsText.count(comparison.previous)) in the 28 \
                before, the same weekdays. Tested against how much the days vary.
                """,
                comment: "kind:tooltip · how sure impressions fell"
            ),
            action: isSearch ? .storePage(locale: locale) : .changes, secondAction: isSearch ? .changes : nil,
            date: now, signal: comparison.ratio, size: FindingSize(downloadRate.map { fall.lost * $0 }, over: recent.length, unit: .downloads)
        )
    }

    private static func impressionOriginWhy(_ origin: FallOrigin, isSearch: Bool) -> String {
        let country = origin.place.countryName
        let now = AnalyticsText.count(Int(origin.now.rounded()))
        let before = AnalyticsText.count(Int(origin.before.rounded()))
        return isSearch
            ? String(
                localized: "Most of it is in \(country): \(now) against \(before) a week. Search ranks the name, subtitle and keywords.",
                comment: "kind:description · why search impressions fell, in one country"
            )
            : String(
                localized: "Most of it is in \(country): \(now) against \(before) a week. Check what was pushed around then.",
                comment: "kind:description · why impressions from a source fell, in one country"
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
