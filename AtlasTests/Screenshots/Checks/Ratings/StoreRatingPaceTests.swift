//
//  StoreRatingPaceTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's lookup takes about 20 questions a minute: Atlas asks a few
/// countries at a time and the others later, and keeps what it knew.
@Suite("StoreRatingLookup · Apple's limit")
struct StoreRatingPaceTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// Counts the countries asked.
    private actor Asked {
        private(set) var countries: Set<String> = []
        func add(_ country: String) { countries.insert(country) }
    }

    private static func country(_ url: URL) -> String {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "country" }?.value?.uppercased() ?? ""
    }

    private static let rated = Data(#"{"results": [{"averageUserRating": 4.5, "userRatingCount": 10}]}"#.utf8)

    @Test func aMinuteTakesEighteenQuestions() async {
        let pace = StoreRatingPace()
        for _ in 0..<StoreRatingPace.perMinute { #expect(await pace.take(at: start)) }
        #expect(await !pace.take(at: start.addingTimeInterval(59)))
        #expect(await pace.take(at: start.addingTimeInterval(60)))
    }

    @Test func aRefusalStopsTheQuestionsForAMinute() async {
        let pace = StoreRatingPace()
        await pace.refused(at: start)
        #expect(await !pace.take(at: start.addingTimeInterval(30)))
        #expect(await pace.take(at: start.addingTimeInterval(61)))
    }

    @Test func theCountriesThatDontFitAreAskedLater() async {
        let asked = Asked()
        let (cache, pace) = (StoreRatingCache(directory: nil), StoreRatingPace())
        func ratings(at date: Date) async -> StoreRatings {
            await StoreRatingLookup(fetch: { url in
                await asked.add(Self.country(url))
                return Self.rated
            }, cache: cache, now: { date }, pace: pace).ratings(appID: "1", countries: RatingsSummary.largeStorefronts)
        }
        let first = await ratings(at: start)
        #expect(first.checked.count == 18)
        #expect(first.checked.isSuperset(of: ["US", "CN", "JP", "GB", "DE", "FR"]), "the largest first")
        let summary = RatingsSummary.make(ratings: first, countries: RatingsSummary.largeStorefronts, reviews: [], version: nil, now: start)
        #expect(summary.missingCountries.count == 22)
        #expect(summary.missingText == "22 countries haven’t answered yet.")

        _ = await ratings(at: start.addingTimeInterval(61))
        let all = await ratings(at: start.addingTimeInterval(122))
        #expect(all.checked == RatingsSummary.largeStorefronts)
        #expect(await asked.countries == RatingsSummary.largeStorefronts)
    }

    @Test func aRefusedCountryKeepsItsLastAnswer() async {
        let cache = StoreRatingCache(directory: nil)
        await cache.keep(StoreRatingCache.Answer(status: .rated(4.1), count: 7, date: start), appID: "1", country: "DE")
        let twoDaysLater = start.addingTimeInterval(2 * 86400)
        let lookup = StoreRatingLookup(
            fetch: { _ in throw StoreRatingRefusal(statusCode: 403) }, cache: cache, now: { twoDaysLater }, pace: StoreRatingPace()
        )
        let ratings = await lookup.ratings(appID: "1", countries: ["DE", "FR"])
        #expect(ratings.status(inCountry: "DE") == .rated(4.1))
        #expect(ratings.count(inCountry: "DE") == 7)
        #expect(ratings.status(inCountry: "FR") == .unknown, "never a country without ratings")
    }
}
