//
//  AppleAdsIdeasAnswerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What Apple Ads answers about ideas, as its documentation writes it.
/// https://developer.apple.com/documentation/apple-ads-platform-api/query-keyword-suggestions
@Suite("AppleAdsAnswer ideas")
struct AppleAdsIdeasAnswerTests {
    @Test func theWordsComeHighestFirstAndOnce() throws {
        let ideas = try #require(AppleAdsAnswer.ideas(in: Data(#"""
        {"result": [
            {"text": "to do list", "popularity": 68}, {"text": "productivity app", "popularity": 85}, {"text": "notes"},
            {"text": "Productivity App", "popularity": 12}, {"popularity": 50}
        ], "pagination": {"offset": 0, "pageSize": 20, "totalCount": 5}}
        """#.utf8)))
        #expect(ideas.map(\.text) == ["productivity app", "to do list", "notes"])
        #expect(ideas.map(\.popularity) == [85, 68, nil])
    }

    @Test func thePhrasesHaveTheirOwnField() throws {
        let data = Data(#"{"result": [{"phrase": "organize my day app", "popularity": 61}, {"phrase": "best productivity apps", "popularity": 82}]}"#.utf8)
        #expect(try #require(AppleAdsAnswer.phrases(in: data)).map(\.text) == ["best productivity apps", "organize my day app"])
        #expect(AppleAdsAnswer.ideas(in: data)?.isEmpty == true)
    }

    @Test func aCategorysWordsComeWithTheCountrysScore() throws {
        let words = try #require(AppleAdsAnswer.mostSearched(in: Data(#"""
        {"result": {"rows": [
            {"week": "2026-12-27", "countryOrRegion": "US", "genre": "LIFESTYLE", "searchTerm": "horoscope", "searchPopularity1to100": 71},
            {"week": "2026-12-27", "countryOrRegion": "US", "genre": "LIFESTYLE", "searchTerm": "recipes", "searchPopularity1to100": 83},
            {"week": "2026-12-27", "countryOrRegion": "US", "genre": "LIFESTYLE", "searchTerm": "no score"}
        ]}}
        """#.utf8)))
        #expect(words == [AppleAdsIdea(text: "recipes", popularity: 83), AppleAdsIdea(text: "horoscope", popularity: 71)])
    }

    @Test func nothingIsAnEmptyListAndAnotherAnswerIsNone() {
        #expect(AppleAdsAnswer.ideas(in: Data(#"{"result": []}"#.utf8)) == [])
        #expect(AppleAdsAnswer.mostSearched(in: Data(#"{"result": {"rows": []}}"#.utf8)) == [])
        #expect(AppleAdsAnswer.ideas(in: Data("<html>".utf8)) == nil)
        #expect(AppleAdsAnswer.phrases(in: Data("<html>".utf8)) == nil)
        #expect(AppleAdsAnswer.mostSearched(in: Data("<html>".utf8)) == nil)
    }
}
