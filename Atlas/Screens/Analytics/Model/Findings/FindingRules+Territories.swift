//
//  FindingRules+Territories.swift
//  Atlas
//

import Foundation

/// Territories that download less often. The headline rate is downloads
/// per impression, source by source: many downloads skip the page (Get in
/// search results), so downloads per page view says more about the mix of
/// sources than about the page.
extension FindingRules {
    /// Territories that download surely less often than the rest of the
    /// app for the same sources (each left out of the rest, all tested
    /// together), the most downloads lost first, with what their page looks
    /// like.
    static func territories(_ dataset: AnalyticsDataset, period: AnalyticsPeriod, context: AnalyticsContext, now: Date) -> [AnalyticsFinding] {
        guard dataset.hasEngagement else { return [] }
        let mixes = conversionByTerritory(dataset.engagement.filter { period.contains($0.day) && !$0.territory.isEmpty })
        let worse = surelyWorse(mixes)
        guard !worse.isEmpty else { return [] }
        let table = BreakdownTable.make(dataset, dimension: .territory, period: period, context: context)
        return worse.sorted { $0.mix.lost > $1.mix.lost }.prefix(territoryLimit).compactMap { code, mix, sureness in
            guard let row = table.rows.first(where: { $0.id == code }) else { return nil }
            return territoryFinding(row, mix: mix, sureness: sureness, appName: dataset.appName, context: context, now: now)
        }
    }

    /// Each territory's downloads of impressions, source by source, against
    /// the rest of the app's for the same source.
    static func conversionByTerritory(_ facts: [EngagementFact]) -> [String: MixComparison] {
        var bySource: [String: (downloads: Int, impressions: Int)] = [:]
        var byTerritory: [String: [String: (downloads: Int, impressions: Int)]] = [:]
        for fact in facts {
            bySource[fact.source, default: (0, 0)].downloads += fact.downloads
            bySource[fact.source, default: (0, 0)].impressions += fact.impressions
            byTerritory[fact.territory, default: [:]][fact.source, default: (0, 0)].downloads += fact.downloads
            byTerritory[fact.territory, default: [:]][fact.source, default: (0, 0)].impressions += fact.impressions
        }
        return byTerritory.mapValues { sources in
            AnalyticsStatistics.compareMix(sources.map { source, counts in
                let all = bySource[source] ?? (0, 0)
                return MixStratum(
                    count: counts.downloads, total: counts.impressions,
                    referenceCount: all.downloads - counts.downloads, referenceTotal: all.impressions - counts.impressions
                )
            })
        }
    }

    /// The territories below the rest once every territory's test is
    /// adjusted for the others (Benjamini–Hochberg), with how sure.
    private static func surelyWorse(_ mixes: [String: MixComparison]) -> [(code: String, mix: MixComparison, sureness: HowSure)] {
        let tested = mixes.filter { $0.value.comparison.outcome != .tooFew }
        let adjusted = AnalyticsStatistics.benjaminiHochberg(tested.mapValues { AnalyticsStatistics.twoSidedP($0.comparison.zScore) })
        return tested.compactMap { code, mix in
            guard mix.comparison.zScore < 0, let probability = adjusted[code],
                  let confidence = AnalyticsStatistics.confidence(score: AnalyticsStatistics.zScore(twoSidedP: probability, sign: -1))
            else { return nil }
            return (code, mix, confidence.howSure)
        }
    }

    private static func territoryFinding(
        _ row: BreakdownRow, mix: MixComparison, sureness: HowSure, appName name: String, context: AnalyticsContext, now: Date
    ) -> AnalyticsFinding {
        let locale = context.locale(for: row.id)
        var causes: [String] = []
        switch context.textState(for: row.id) {
        case .machineTranslated: causes.append(String(localized: "The \(locale?.name ?? "") page is machine-translated."))
        case .noPage: causes.append(String(localized: "No page in its language; it shows \(locale?.name ?? "")."))
        case .written, nil: break
        }
        var second: FindingAction?
        if context.hasOwnScreenshots(for: row.id) == false {
            causes.append(String(localized: "It uses another language’s screenshots."))
            second = .screenshots(locale: locale?.code)
        }
        let why = causes.isEmpty
            ? String(localized: """
            Its page is in its own language. Check the first lines and first three screenshots.
            """)
            : causes.joined(separator: " ")
        let expected = mix.expectedFraction.map(AnalyticsText.percent) ?? "—"
        return AnalyticsFinding(
            id: "territory.downloads.\(row.id)", source: .builtIn,
            title: String(localized: "\(row.name) downloads less often than \(name)’s average."),
            why: why,
            numbers: [
                FindingNumber(
                    label: String(localized: "Downloads per impression", comment: "kind:label · a finding's number"), value: mix.rate.text,
                    note: String(localized: "\(name) elsewhere \(expected)", comment: "kind:label · the rest of the app's rate for the same sources")
                ),
                FindingNumber(label: String(localized: "Page views per impression"), value: row.viewRate.text),
                FindingNumber(
                    label: String(localized: "At the usual rate, 28 days", comment: "kind:label · a finding's number: what the country could bring"),
                    value: String(localized: "+\(AnalyticsText.count(Int(mix.lost.rounded()))) downloads", comment: "kind:label · a finding's number")
                ),
            ],
            sureness: sureness,
            surenessDetail: String(
                localized: "\(AnalyticsText.count(mix.count)) downloads from \(AnalyticsText.count(mix.total)) impressions; \(AnalyticsText.count(Int(mix.expected.rounded()))) at the rest of \(name)’s rate for each source.",
                comment: "kind:tooltip · how sure a territory downloads less, source by source"
            ),
            action: .storePage(locale: locale?.code), secondAction: second, date: now, signal: mix.rate.fraction, gain: mix.lost
        )
    }
}
