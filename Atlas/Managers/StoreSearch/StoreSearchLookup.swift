//
//  StoreSearchLookup.swift
//  Atlas
//

import Foundation

/// Asks Apple's public search which apps it shows for a word in a country
/// (README-DS §25). One request per word and country, at most once a day
/// (`cache`), in the turns every itunes.apple.com request shares (`pace`):
/// Apple calls its limit approximate and doesn't promise it, so a refusal
/// stops everyone for a minute.
struct StoreSearchLookup: Sendable {
    /// Fetches a URL's body: Apple's, or canned data in tests and scenes.
    var fetch: @Sendable (URL) async throws -> Data
    /// The answers kept from today; nil asks every time.
    var cache: StoreSearchCache?
    var pace: StoreRatingPace
    var now: @Sendable () -> Date = { Date() }
    /// Waits until Apple may be asked again; false when it was cancelled.
    var wait: @Sendable () async -> Bool = { await StoreRatingPace.nextMinute() }

    /// The real one.
    static let live = StoreSearchLookup(fetch: StorePublicRequest.data(from:), cache: .shared, pace: .shared)

    /// Answers nothing and asks nobody: services that don't say otherwise.
    static let none = StoreSearchLookup(fetch: { _ in throw URLError(.notConnectedToInternet) }, cache: nil, pace: StoreRatingPace())

    func outcome(for query: StoreSearchQuery) async -> StoreSearchOutcome {
        let date = now()
        if let kept = await cache?.answer(for: query, at: date) { return .found(kept) }
        guard let url = query.url else { return .failed }
        guard await pace.take(at: date) else { return await .waits(isRefused: pace.isRefused(at: date)) }
        do {
            let answer = try await StoreSearchAnswer(data: fetch(url), date: date)
            await cache?.keep(answer, for: query)
            return .found(answer)
        } catch {
            guard (error as? StoreRatingRefusal)?.isTooMany == true else { return .failed }
            await pace.refused(at: date)
            return .waits(isRefused: true)
        }
    }
}
