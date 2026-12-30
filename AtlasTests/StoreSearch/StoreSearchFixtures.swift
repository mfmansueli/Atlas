//
//  StoreSearchFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Canned answers of Apple's public search. Nothing asks Apple.
enum StoreSearchFixtures {
    static let date = Date(timeIntervalSince1970: 1_800_000_000)

    /// The search's JSON for `apps`, in the order given.
    static func body(_ apps: [(name: String, ratings: Int)]) -> Data {
        let results: [[String: Any]] = apps.enumerated().map { index, app in
            ["trackId": 100 + index, "trackName": app.name, "userRatingCount": app.ratings, "wrapperType": "software"]
        }
        return (try? JSONSerialization.data(withJSONObject: ["resultCount": results.count, "results": results])) ?? Data()
    }

    static func answer(_ apps: [(name: String, ratings: Int)], at date: Date = date) -> StoreSearchAnswer {
        StoreSearchAnswer(
            apps: apps.enumerated().map { StoreSearchApp(id: 100 + $0.offset, name: $0.element.name, ratingCount: $0.element.ratings) }, date: date
        )
    }

    /// `term` of a search URL.
    static func term(of url: URL) -> String {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "term" }?.value ?? ""
    }

    /// Two apps for any word, one of them named after it.
    static func anyBody(for url: URL) -> Data {
        body([(name: "\(term(of: url)) Diary", ratings: 5000), (name: "Quiet Pages", ratings: 20)])
    }

    /// A search with a log of what it was asked.
    static func lookup(
        asked: AskedURLs = AskedURLs(), cache: StoreSearchCache? = nil, pace: StoreRatingPace = StoreRatingPace(), now: Date = date,
        fetch: @escaping @Sendable (URL) async throws -> Data = { anyBody(for: $0) }
    ) -> StoreSearchLookup {
        StoreSearchLookup(fetch: { url in
            asked.add(url)
            return try await fetch(url)
        }, cache: cache, pace: pace, now: { now }, wait: { false })
    }
}
