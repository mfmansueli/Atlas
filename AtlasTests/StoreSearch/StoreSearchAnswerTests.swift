//
//  StoreSearchAnswerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Reading the public search: sorted by ratings, never in Apple's order.
@Suite("StoreSearchAnswer")
struct StoreSearchAnswerTests {
    @Test func appsAreSortedByRatingsAndApplesOrderIsGone() throws {
        let data = StoreSearchFixtures.body([(name: "First", ratings: 3), (name: "Second", ratings: 900), (name: "Third", ratings: 40)])
        let answer = try StoreSearchAnswer(data: data, date: StoreSearchFixtures.date)
        #expect(answer.apps.map(\.name) == ["Second", "Third", "First"])
        let other = StoreSearchFixtures.answer([(name: "B", ratings: 5), (name: "A", ratings: 5)])
        #expect(other.apps.map(\.name) == ["A", "B"], "Even ones go by name")
    }

    @Test func whatIsntAnAppOrComesTwiceIsLeftOut() throws {
        let data = Data(#"{"results": [{"trackId": 1, "trackName": "One"}, {"trackId": 1, "trackName": "One"}, {"collectionName": "Album"}]}"#.utf8)
        let answer = try StoreSearchAnswer(data: data, date: StoreSearchFixtures.date)
        #expect(answer.apps == [StoreSearchApp(id: 1, name: "One", ratingCount: 0)])
    }

    @Test func atMostTenAreCounted() throws {
        let data = StoreSearchFixtures.body((1...14).map { (name: "App \($0)", ratings: $0) })
        #expect(try StoreSearchAnswer(data: data, date: StoreSearchFixtures.date).apps.count == StoreSearchQuery.appCount)
    }

    @Test func anythingElseThrows() {
        #expect(throws: (any Error).self) { try StoreSearchAnswer(data: Data("<html>".utf8), date: StoreSearchFixtures.date) }
    }
}
