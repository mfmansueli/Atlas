//
//  FindingRules+Languages.swift
//  Atlas
//

import Foundation

/// The language to add next: the country that saw the app most, among
/// those whose App Store shows a language the app has no page in.
extension FindingRules {
    /// Fewer impressions than this in the days counted say little about a
    /// country.
    static let languageMinimumImpressions = 100

    /// "India can read your page in Hindi". Only from Apple's own table, and
    /// only one: the next one shows once this language is there, or this
    /// is dismissed.
    static func missingLanguage(_ dataset: AnalyticsDataset, period: AnalyticsPeriod, context: AnalyticsContext, now: Date) -> [AnalyticsFinding] {
        guard dataset.hasEngagement, !context.pageLocales.isEmpty else { return [] }
        var seen: [String: Int] = [:]
        var all = 0
        for fact in dataset.engagement where period.contains(fact.day) {
            all += fact.impressions
            if !fact.territory.isEmpty { seen[fact.territory, default: 0] += fact.impressions }
        }
        let found = seen.compactMap { territory, impressions -> (territory: String, code: String, impressions: Int)? in
            guard impressions >= languageMinimumImpressions, let code = context.missingLanguage(for: territory),
                  StoreLanguageTable.codes(in: territory).contains(code)
            else { return nil }
            return (territory, code, impressions)
        }
        guard let top = found.max(by: { ($0.impressions, $1.territory) < ($1.impressions, $0.territory) }) else { return [] }
        return [languageFinding(top, of: all, days: period.length, context: context, now: now)]
    }

    private static func languageFinding(
        _ found: (territory: String, code: String, impressions: Int), of all: Int, days: Int, context: AnalyticsContext, now: Date
    ) -> AnalyticsFinding {
        let (territory, code, impressions) = found
        let country = TerritoryCatalog.standard.territory(alpha2: territory)?.name ?? territory
        let language = StoreLanguageTable.name(of: code)
        let times = AnalyticsText.count(impressions)
        let page = context.locale(for: territory)?.name ?? ""
        return AnalyticsFinding(
            id: "language.\(territory).\(code)", source: .builtIn,
            title: String(localized: "\(country) can read your page in \(language)", comment: "kind:suggestion-title · a language to add, from Apple’s table"),
            why: String(
                localized: "It saw the app \(times) times in \(days) days, on your \(page) page.",
                comment: "kind:why · a country whose App Store shows a language the app has no page in"
            ),
            numbers: [
                FindingNumber(
                    label: String(localized: "Impressions, \(days) days", comment: "kind:label · a finding's number"), value: times,
                    note: all > 0
                        ? String(localized: "\(AnalyticsText.wholePercent(Double(impressions) / Double(all))) of all", comment: "kind:label · a country's share of the app's impressions")
                        : nil
                ),
                FindingNumber(label: String(localized: "Page shown there", comment: "kind:label · a finding's number"), value: page),
            ],
            sureness: .sure,
            surenessDetail: String(
                localized: "Apple’s list of languages for each country, read \(StoreLanguageTable.readOn). It doesn’t say how many more people a language brings.",
                comment: "kind:tooltip · how sure a country’s App Store shows a language"
            ),
            action: .storePage(locale: nil), date: now, signal: Double(impressions)
        )
    }
}
