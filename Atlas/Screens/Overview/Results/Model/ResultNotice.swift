//
//  ResultNotice.swift
//  Atlas
//

import Foundation

/// The notification Results sends when a change's reading is out (board
/// 98): the first on day 8, after a full week, and the final on day 28.
/// Title at most 6 words, body at most 14, ending with the app. Each is
/// sent once (`identifier`).
struct ResultNotice: Hashable, Sendable {
    enum Kind: String, Hashable, Sendable {
        case first
        case final
    }

    var kind: Kind
    var changeID: MeasuredChange.ID
    var title: String
    var body: String

    /// "result.first.<change>", which dedupes it.
    var identifier: String { Self.identifier(kind, changeID: changeID) }

    static func identifier(_ kind: Kind, changeID: MeasuredChange.ID) -> String {
        "result.\(kind.rawValue).\(changeID)"
    }

    var notifierKind: AtlasNotifier.Kind { kind == .first ? .resultFirst : .resultFinal }

    /// The notices due for `entries` that weren't sent yet: the newest
    /// reading of each change only.
    static func due(_ entries: [ResultEntry], appName: String, sent: Set<String>) -> [ResultNotice] {
        entries.compactMap { entry -> ResultNotice? in
            guard let reading = entry.reading, !reading.isEarly else { return nil }
            let kind: Kind = reading.isFinal ? .final : .first
            // Day 28 is over, but Apple is still finishing its last days:
            // the final notice waits for them.
            if kind == .final, let result = entry.result, !result.isFinal { return nil }
            guard !sent.contains(identifier(kind, changeID: entry.id)) else { return nil }
            return make(entry, kind: kind, reading: reading, appName: appName)
        }
    }

    static func make(_ entry: ResultEntry, kind: Kind, reading: ResultReading, appName: String) -> ResultNotice? {
        let name = ResultWords.newName(entry.change.kind)
        guard let verdict = entry.verdict else {
            // A price: Pricing → Results reads it; the notice says when next.
            let next = Calendar.current.date(byAdding: .day, value: ResultReading.firstDays, to: reading.firstReading) ?? reading.finalReading
            return ResultNotice(
                kind: kind, changeID: entry.id,
                title: String(localized: "\(entry.change.title): read in Pricing", comment: "kind:notification-title · Results, a price"),
                body: String(
                    localized: "\(reading.day) days of \(ResultReading.window) in \(appName). Next reading \(ResultReading.dayText(next)).",
                    comment: "kind:notification-body · Results, a price"
                )
            )
        }
        // Apple's reports for those days haven't arrived, or they can't
        // tell yet: nothing to say.
        guard verdict != .tooEarly else { return nil }
        let sure = entry.howSure?.word.localizedLowercase
        let metric = entry.change.stage.map { ResultWords.metric($0, kind: entry.change.kind) } ?? entry.change.shortTitle
        switch kind {
        case .first:
            return ResultNotice(
                kind: .first, changeID: entry.id,
                title: String(localized: "First reading: \(name)", comment: "kind:notification-title · Results, day 8"),
                body: String(
                    localized: "\(firstLine(verdict, metric: metric, howSure: sure)) Day \(reading.day) of \(ResultReading.window) in \(appName).",
                    comment: "kind:notification-body · Results, day 8"
                )
            )
        case .final:
            let title = sure.map { "\(entry.change.shortTitle): \(verdict.word.localizedLowercase), \($0)" }
                ?? "\(entry.change.shortTitle): \(verdict.word.localizedLowercase)"
            return ResultNotice(kind: .final, changeID: entry.id, title: title, body: finalLine(entry, verdict: verdict, metric: metric, appName: appName))
        }
    }

    /// "Search impressions 410 → 620 a week after 28 days in Alba."
    private static func finalLine(_ entry: ResultEntry, verdict: Verdict, metric: String, appName: String) -> String {
        let numbers = entry.result.map(\.beforeAfterText) ?? ""
        return switch verdict {
        case .worse:
            String(localized: "\(metric) \(numbers) after 28 days. Keep or restore in \(appName).", comment: "kind:notification-body · Results, final and worse")
        case .tooFew:
            String(localized: "28 days brought too few people to tell in \(appName).", comment: "kind:notification-body · Results, final and too few")
        default: String(localized: "\(metric) \(numbers) after 28 days in \(appName).", comment: "kind:notification-body · Results, final")
        }
    }

    /// "Page opens from search look lower (fairly sure)."
    private static func firstLine(_ verdict: Verdict, metric: String, howSure: String?) -> String {
        let sure = howSure ?? ""
        return switch verdict {
        case .worse: String(localized: "\(metric) look lower (\(sure)).", comment: "kind:notification-body · Results, day 8")
        case .better: String(localized: "\(metric) look higher (\(sure)).", comment: "kind:notification-body · Results, day 8")
        case .tooFew: String(localized: "Too few people yet to tell.", comment: "kind:notification-body · Results, day 8")
        default: String(localized: "\(metric) look about the same so far.", comment: "kind:notification-body · Results, day 8")
        }
    }
}
