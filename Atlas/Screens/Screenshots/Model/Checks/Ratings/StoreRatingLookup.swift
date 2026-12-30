//
//  StoreRatingLookup.swift
//  Atlas
//

import Foundation

/// Reads an app's average rating and its count per country from the
/// iTunes Lookup API, the numbers the App Store shows on the app's page
/// there. Answers are kept a day per storefront (`cache`), so each country
/// is asked at most once a day, a few at a time (`pace`).
struct StoreRatingLookup: Sendable {
    /// Fetches a URL's body; URLSession by default, canned data in tests.
    /// Throws `StoreRatingRefusal` when Apple answers with an error.
    var fetch: @Sendable (URL) async throws -> Data = StorePublicRequest.data(from:)

    /// The answers kept from earlier lookups; nil asks every time.
    var cache: StoreRatingCache? = .shared
    var now: @Sendable () -> Date = { Date() }
    /// Shared by every lookup: Apple counts the calls, not the apps.
    var pace: StoreRatingPace = .shared

    /// Countries asked at once.
    private static let width = 4

    /// The storefronts asked first when they don't all fit in a minute.
    private static let first = ["US", "CN", "JP", "GB", "DE", "FR", "KR", "CA", "AU", "BR", "IT", "ES", "MX", "IN"]

    /// Takes today's answers and asks for the others, as many as Apple's
    /// limit has room for now. A country that isn't asked or can't be read
    /// gives its last answer, or stays unknown: asking again a minute later
    /// (`StoreRatingPace.minute`) goes on with those.
    func ratings(appID: String, countries: Set<String>) async -> StoreRatings {
        // The Sample App isn't on the App Store.
        if SampleStage.isOpen, appID == SampleApps.AppID.lumen { return SampleReviewsData.ratings(in: countries) }
        let date = now()
        var ratings = StoreRatings.unchecked
        var asking: [String] = []
        for country in countries {
            if let kept = await cache?.answer(appID: appID, country: country, at: date) {
                ratings.record(kept.status, count: kept.count, inCountry: country)
            } else {
                asking.append(country)
                guard let last = await cache?.lastAnswer(appID: appID, country: country) else { continue }
                ratings.record(last.status, count: last.count, inCountry: country)
            }
        }
        return await withTaskGroup(of: (String, Reading).self) { group in
            var waiting = Self.ordered(asking).makeIterator()
            for _ in 0..<Self.width {
                guard let country = waiting.next() else { break }
                group.addTask { await (country, ask(country, appID: appID, at: date)) }
            }
            for await (country, reading) in group {
                ratings.record(reading.status, count: reading.count, inCountry: country)
                if reading.status != .unknown {
                    await cache?.keep(StoreRatingCache.Answer(status: reading.status, count: reading.count, date: date), appID: appID, country: country)
                }
                if let next = waiting.next() { group.addTask { await (next, ask(next, appID: appID, at: date)) } }
            }
            return ratings
        }
    }

    /// One country's answer; unknown when there's no room for the call this
    /// minute, or it failed.
    private func ask(_ country: String, appID: String, at date: Date) async -> Reading {
        let unknown = Reading(status: .unknown, count: nil)
        guard let url = Self.url(appID: appID, country: country), await pace.take(at: date) else { return unknown }
        do {
            return try await Self.reading(in: fetch(url))
        } catch {
            if (error as? StoreRatingRefusal)?.isTooMany == true { await pace.refused(at: date) }
            return unknown
        }
    }

    /// The largest storefronts first, then by code.
    static func ordered(_ countries: [String]) -> [String] {
        countries.sorted { lhs, rhs in
            (first.firstIndex(of: lhs) ?? first.count, lhs) < (first.firstIndex(of: rhs) ?? first.count, rhs)
        }
    }

    /// What one answer says: the average (or none yet) and how many
    /// ratings it's from.
    struct Reading: Hashable, Sendable {
        var status: StoreRatings.Status
        var count: Int?
    }

    /// `https://itunes.apple.com/lookup?id=…&country=de`.
    static func url(appID: String, country: String) -> URL? {
        var components = URLComponents(string: "https://itunes.apple.com/lookup")
        components?.queryItems = [
            URLQueryItem(name: "id", value: appID),
            URLQueryItem(name: "country", value: country.lowercased()),
        ]
        return components?.url
    }

    /// The first result's `averageUserRating`. No result (not sold in that
    /// country) or no ratings yet is unrated; anything else unreadable is
    /// unknown.
    static func status(in data: Data) -> StoreRatings.Status {
        reading(in: data).status
    }

    /// The first result's `averageUserRating` and `userRatingCount`.
    static func reading(in data: Data) -> Reading {
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data) else { return Reading(status: .unknown, count: nil) }
        guard let app = answer.results.first, let average = app.averageUserRating, (app.userRatingCount ?? 1) > 0 else {
            return Reading(status: .unrated, count: nil)
        }
        return Reading(status: .rated(average), count: app.userRatingCount)
    }

    private struct Answer: Decodable {
        var results: [AnswerApp]
    }

    private struct AnswerApp: Decodable {
        var averageUserRating: Double?
        var userRatingCount: Int?
    }
}
