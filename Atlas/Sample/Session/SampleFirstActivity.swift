//
//  SampleFirstActivity.swift
//  Atlas
//

import Foundation

/// The Activity the first Sample App (Dec 30, 2026) saved in its folder,
/// with languages and prices Lumen no longer has. The folder doesn't say
/// its age, so the two pushes are known by their own words.
@MainActor
enum SampleFirstActivity {
    /// Today's made-up pushes take the place of the first two. The person's
    /// own stay. A push or a waiting change of theirs that touches something
    /// of the first two keeps them until Start Over, since it tells the rest
    /// of their story.
    static func refresh(_ history: PushHistory, prices: PriceChangeHistoryStore, queued: [PendingChange]) {
        let oldest = Array(history.records.suffix(2))
        guard oldest.count == 2, areTexts(oldest[0]), arePrices(oldest[1]) else { return }
        let came = Set(oldest.flatMap(\.pushed).map(\.id))
        let since = history.records.dropLast(2).flatMap { $0.pushed + $0.failedChanges } + queued
        guard !since.contains(where: { came.contains($0.id) }) else { return }
        let records = SamplePushHistory.records
        history.replace(Set(oldest.map(\.id)), with: records)
        records.reversed().forEach { prices.record(push: $0) }
    }

    // MARK: - Knowing them

    /// 24 texts, three of them in languages Lumen's page no longer has.
    private static func areTexts(_ record: PushRecord) -> Bool {
        let subtitles: [(StoreLocale, String)] = [
            (.korean, "매일 쓰는 일기"), (.dutch, "Je dagboek voor elke dag"), (.swedish, "Din dagbok för varje dag"),
        ]
        return record.pushed.count == 24 && subtitles.allSatisfy { locale, older in
            let field = ".\(locale.code).\(ListingField.subtitle.rawValue)"
            return record.pushed.contains { $0.id.hasSuffix(field) && $0.oldValue == older }
        }
    }

    /// Three prices whose price points were only names: "MEX-new".
    private static func arePrices(_ record: PushRecord) -> Bool {
        record.pushed.count == 3 && record.pushed.allSatisfy { change in
            let body = change.requests.first?.body
            let request = body.flatMap { try? JSONDecoder().decode(SubscriptionPriceCreateRequest.self, from: $0) }
            return request?.pricePointID.hasSuffix("-new") == true
        }
    }
}
