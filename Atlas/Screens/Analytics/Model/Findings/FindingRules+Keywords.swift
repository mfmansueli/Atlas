//
//  FindingRules+Keywords.swift
//  Atlas
//

import Foundation

/// Languages whose keywords field is far from full. It needs no traffic to
/// be true, so a small app gets it too.
extension FindingRules {
    /// This many free characters fit three or four more words.
    static let keywordFreeCharacters = 30
    /// Languages named in the finding, at most.
    static let keywordNumbers = 3

    static func keywordRoom(_ context: AnalyticsContext, now: Date) -> [AnalyticsFinding] {
        let room = context.keywords.filter { $0.free >= keywordFreeCharacters }.sorted { ($0.used, $0.locale.name) < ($1.used, $1.locale.name) }
        guard let emptiest = room.first else { return [] }
        let limit = KeywordAnalysis.limit.maximum
        let title = room.count == 1
            ? String(localized: "\(emptiest.locale.name) keywords have \(emptiest.free) characters free", comment: "kind:suggestion-title")
            : String(localized: "Keywords have room in \(room.count) languages", comment: "kind:suggestion-title")
        return [AnalyticsFinding(
            id: "keywords.room", source: .builtIn, title: title,
            why: String(
                localized: "\(emptiest.locale.name) uses \(emptiest.used) of \(limit). Search matches these words, so more of them can bring more people.",
                comment: "kind:why · a finding: a keywords field with free room"
            ),
            numbers: room.prefix(keywordNumbers).map { language in
                FindingNumber(
                    label: language.locale.name,
                    value: String(localized: "\(language.used) of \(limit)", comment: "kind:label · characters used in a language's keywords")
                )
            },
            sureness: .sure,
            surenessDetail: String(
                localized: "The room is counted as App Store Connect counts it. How many people more words bring isn’t known.",
                comment: "kind:tooltip · how sure a keywords field has room"
            ),
            action: .storePage(locale: emptiest.locale.code), date: now, signal: Double(emptiest.used)
        )]
    }
}
