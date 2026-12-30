//
//  StoreSearchLookupTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Asking the public search: once a day, in the turns every request to
/// itunes.apple.com shares, stopping when Apple refuses.
@MainActor
@Suite("StoreSearchLookup")
struct StoreSearchLookupTests {
    private let start = StoreSearchFixtures.date
    private let asked = AskedURLs()

    @Test func aWordIsAskedOnceADay() async {
        let cache = StoreSearchCache(directory: nil)
        let query = StoreSearchQuery("mood", country: "US")
        let first = await StoreSearchFixtures.lookup(asked: asked, cache: cache).outcome(for: query)
        let again = await StoreSearchFixtures.lookup(asked: asked, cache: cache, now: start.addingTimeInterval(3600)).outcome(for: query)
        #expect(first == again)
        #expect(asked.all.count == 1)
        _ = await StoreSearchFixtures.lookup(asked: asked, cache: cache, now: start.addingTimeInterval(25 * 3600)).outcome(for: query)
        #expect(asked.all.count == 2)
    }

    @Test(arguments: [403, 429])
    func aRefusalStopsEveryoneForAMinute(statusCode: Int) async {
        let pace = StoreRatingPace()
        let refusing = StoreSearchFixtures.lookup(asked: asked, pace: pace) { _ in throw StoreRatingRefusal(statusCode: statusCode) }
        #expect(await refusing.outcome(for: StoreSearchQuery("mood", country: "US")) == .waits(isRefused: true))
        #expect(await pace.take(at: start.addingTimeInterval(30)) == false, "The ratings wait too")
        let next = StoreSearchFixtures.lookup(asked: asked, pace: pace, now: start.addingTimeInterval(30))
        #expect(await next.outcome(for: StoreSearchQuery("diary", country: "US")) == .waits(isRefused: true))
        #expect(asked.all.count == 1, "Nothing is asked while Apple wants a pause")
        #expect(await pace.take(at: start.addingTimeInterval(61)))
    }

    @Test func aFullMinuteWaitsWithoutAsking() async {
        let pace = StoreRatingPace()
        for _ in 0..<StoreRatingPace.perMinute {
            _ = await pace.take(at: start)
        }
        let outcome = await StoreSearchFixtures.lookup(asked: asked, pace: pace).outcome(for: StoreSearchQuery("mood", country: "US"))
        #expect(outcome == .waits(isRefused: false))
        #expect(asked.all.isEmpty)
    }

    @Test func otherErrorsFailAndArentKept() async {
        let cache = StoreSearchCache(directory: nil)
        let query = StoreSearchQuery("mood", country: "US")
        for error in [StoreRatingRefusal(statusCode: 500), URLError(.notConnectedToInternet)] as [any Error] {
            let lookup = StoreSearchFixtures.lookup(asked: asked, cache: cache) { _ in throw error }
            #expect(await lookup.outcome(for: query) == .failed)
        }
        #expect(await StoreSearchFixtures.lookup(cache: cache) { _ in Data("<html>".utf8) }.outcome(for: query) == .failed)
        #expect(await cache.answer(for: query, at: start) == nil)
    }

    @Test func onceOneWaitsTheRestWaitWithoutAsking() async {
        let words = (1...12).map { "word\($0)" }
        let lookup = StoreSearchFixtures.lookup(asked: asked) { url in
            if StoreSearchFixtures.term(of: url) == "word4" { throw StoreRatingRefusal(statusCode: 403) }
            return StoreSearchFixtures.anyBody(for: url)
        }
        var outcomes: [String: StoreSearchOutcome] = [:]
        await lookup.ask(words.map { StoreSearchQuery($0, country: "US") }) { outcomes[$0.word] = $1 }
        #expect(outcomes.count == words.count, "Every word gets an outcome")
        #expect(outcomes["word4"] == .waits(isRefused: true))
        #expect(outcomes["word12"] == .waits(isRefused: true))
        #expect(asked.all.count <= 4 + StoreSearchLookup.width)
        #expect(!asked.words.contains("word12"))
    }

    @Test func servicesWithoutOneAskNobody() async {
        #expect(await StoreSearchLookup.none.outcome(for: StoreSearchQuery("mood", country: "US")) == .failed)
        #expect(FakeStorePageServices().storeSearch.cache == nil)
    }
}
