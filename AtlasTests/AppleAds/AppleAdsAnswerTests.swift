//
//  AppleAdsAnswerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Reading what Apple Ads answers, on answers written after its
/// documentation.
@Suite("AppleAdsAnswer")
struct AppleAdsAnswerTests {
    @Test func theToken() throws {
        let token = try #require(AppleAdsAnswer.token(in: Data(#"{"access_token": "abc", "token_type": "Bearer", "expires_in": 3600}"#.utf8)))
        #expect(token.accessToken == "abc")
        #expect(token.expiresIn == 3600)
        #expect(AppleAdsAnswer.token(in: Data(#"{"error": "invalid_client"}"#.utf8)) == nil)
    }

    @Test func eachAccountOnce() {
        let data = Data(#"""
        {"result": {"acls": [
          {"adAccount": {"id": 1, "name": "Northpier"}, "roles": ["API Account Read Only"]},
          {"adAccount": {"id": 1, "name": "Northpier"}}, {"adAccount": {"id": 2}}, {"roles": []}
        ]}}
        """#.utf8)
        #expect(AppleAdsAnswer.accounts(in: data) == [AppleAdsAccount(id: 1, name: "Northpier"), AppleAdsAccount(id: 2, name: "2")])
        #expect(AppleAdsAnswer.accounts(in: Data(#"{"result": {}}"#.utf8)) == [])
        #expect(AppleAdsAnswer.accounts(in: Data("<html>".utf8)) == nil)
    }

    @Test func theNewestMonthsScoresCountOnce() throws {
        let data = Data(#"""
        {"result": {"rows": [
          {"month": "2026-10", "countryOrRegion": "US", "genre": "A", "searchTerm": "mood", "searchPopularity1to100": 80},
          {"month": "2026-11", "countryOrRegion": "US", "genre": "A", "searchTerm": "Mood", "searchPopularity1to100": 47},
          {"month": "2026-11", "countryOrRegion": "US", "genre": "B", "searchTerm": "mood", "searchPopularity1to100": 47},
          {"month": "2026-11", "countryOrRegion": "GB", "genre": "A", "searchTerm": "diary", "searchPopularity1to100": 66},
          {"month": "2026-11", "countryOrRegion": "US", "genre": "A", "searchTerm": "habit"}
        ]}}
        """#.utf8)
        let popularity = try #require(AppleAdsAnswer.popularity(in: data, country: "US"))
        #expect(popularity.month == AppleAdsMonth(year: 2026, month: 11))
        #expect(popularity.scores == ["mood": 47])
    }

    @Test func noRowsIsNoScoreNotAnError() {
        let popularity = AppleAdsAnswer.popularity(in: Data(#"{"result": {"rows": []}}"#.utf8), country: "us")
        #expect(popularity == AppleAdsPopularity(country: "US", month: nil, scores: [:]))
    }

    @Test func whatAppleSaidGoesInDetails() {
        let api = Data(#"{"error": {"code": "FORBIDDEN", "message": "Not allowed."}}"#.utf8)
        #expect(AppleAdsAnswer.errorDetails(in: api, statusCode: 403) == "HTTP 403 · FORBIDDEN · Not allowed.")
        #expect(AppleAdsAnswer.errorDetails(in: Data(#"{"error": "invalid_client"}"#.utf8), statusCode: 400) == "HTTP 400 · invalid_client")
        #expect(AppleAdsAnswer.errorDetails(in: Data(), statusCode: 502) == "HTTP 502")
    }
}
