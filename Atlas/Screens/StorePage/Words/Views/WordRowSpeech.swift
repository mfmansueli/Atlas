//
//  WordRowSpeech.swift
//  Atlas
//

import Foundation

/// A table row's facts in one sentence each, for VoiceOver.
enum WordRowSpeech {
    static func text(for row: WordRow, hasPopularity: Bool) -> String {
        [hasPopularity ? popularity(row.score) : nil, counts(row.reading)].compactMap(\.self).joined(separator: " ")
    }

    private static func popularity(_ score: AppleAdsScore) -> String? {
        switch score {
        case let .value(value): String(localized: "Popularity \(value) of 100.", comment: "kind:accessibility-label · Check Words, a row")
        case .none: String(localized: "No popularity score.", comment: "kind:accessibility-label · Check Words, a row")
        case .reading, .unread: nil
        }
    }

    private static func counts(_ reading: WordReading) -> String {
        switch reading {
        case .reading: String(localized: "Reading Apple’s search.", comment: "kind:accessibility-label · Check Words, a row")
        case .waiting: String(localized: "Waiting for its turn.", comment: "kind:accessibility-label · Check Words, a row")
        case .failed: String(localized: "Apple’s search didn’t answer.", comment: "kind:accessibility-label · Check Words, a row")
        case let .read(facts) where facts.total == 0:
            String(localized: "Apple’s search shows no apps for it.", comment: "kind:accessibility-label · Check Words, a row")
        case let .read(facts):
            String(
                localized: """
                \(facts.withManyRatings) of \(facts.total) apps with \(AnalyticsText.thousand) ratings or more, \(facts.withWordInName) \
                with the word in the name.
                """,
                comment: "kind:accessibility-label · Check Words, a row"
            )
        }
    }
}
