//
//  AppleAdsRequestTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The only requests Atlas makes to Apple Ads: a token, the accounts, the
/// popularity, the ideas and a category's words. None can change anything
/// there.
@Suite("AppleAdsRequest")
struct AppleAdsRequestTests {
    @Test func theTokenRequestIsAFormWithTheSecretInItsBody() throws {
        let request = try #require(AppleAdsRequest.token(clientID: "SEARCHADS.a+b", secret: "one.two.three"))
        #expect(request.url?.absoluteString == "https://appleid.apple.com/auth/oauth2/token")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/x-www-form-urlencoded")
        let body = try #require(request.httpBody.map { String(bytes: $0, encoding: .utf8) })
        #expect(body == "grant_type=client_credentials&client_id=SEARCHADS.a%2Bb&client_secret=one.two.three&scope=searchadsorg")
    }

    @Test func theAccountsAreAGet() throws {
        let request = try #require(AppleAdsRequest.accounts(token: "t"))
        #expect(request.url?.absoluteString == "https://api.ads.apple.com/v1/acls")
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer t")
    }

    @Test func thePopularityQuestionNamesTheAccountTheCountryAndTheWords() throws {
        let request = try #require(try AppleAdsRequest.popularity(
            of: ["mood", "self care"], in: "us", accountID: 42, token: "t", latest: AppleAdsMonth(year: 2026, month: 1)
        ))
        #expect(request.url?.absoluteString == "https://api.ads.apple.com/v1/insights/apps/search-term-popularity/query")
        #expect(request.value(forHTTPHeaderField: "X-AP-Context") == "adAccountId=42")
        let data = try #require(request.httpBody)
        let body = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(body["fields"] as? [String] == ["searchPopularity1to100"])
        let filters = try #require(body["filters"] as? [[String: Any]])
        #expect(filters.map { $0["field"] as? String } == ["countryOrRegion", "searchTerm"])
        #expect(filters.map { $0["operator"] as? String } == ["IN", "IN"])
        #expect(filters.map { $0["value"] as? [String] } == [["US"], ["mood", "self care"]])
        let range = try #require(body["timeRange"] as? [String: String])
        #expect(range == ["start": "2025-12-01", "end": "2026-01-31", "timeZone": "UTC", "granularity": "MONTHLY"])
        #expect(Set(body.keys) == ["fields", "filters", "timeRange", "pagination"])
    }

    // MARK: - Ideas

    private func body(of request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func filters(of request: URLRequest) throws -> [String: [String]] {
        let filters = try #require(body(of: request)["filters"] as? [[String: Any]])
        return Dictionary(uniqueKeysWithValues: filters.compactMap { filter in
            guard let field = filter["field"] as? String, let value = filter["value"] as? [String] else { return nil }
            return (field, value)
        })
    }

    /// Apple's page says to sort by popularity; its API refuses that, so no
    /// order is asked for.
    @Test func theIdeasQuestionNamesTheAppAndTheCountry() throws {
        let request = try #require(try AppleAdsRequest.ideas(for: "123456", in: "us", accountID: 42, token: "t"))
        #expect(request.url?.absoluteString == "https://api.ads.apple.com/v1/suggestions/keywords/query")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "X-AP-Context") == "adAccountId=42")
        #expect(try filters(of: request) == ["promotedObjectId": ["123456"], "promotedObjectType": ["APPSTORE_APP"], "countriesOrRegions": ["US"]])
        #expect(try Set(body(of: request).keys) == ["filters", "pagination"])
    }

    /// Apple has no country or language for its phrases.
    @Test func thePhrasesQuestionNamesOnlyTheApp() throws {
        let request = try #require(try AppleAdsRequest.phrases(for: "123456", accountID: 42, token: "t"))
        #expect(request.url?.absoluteString == "https://api.ads.apple.com/v1/suggestions/phrases/query")
        #expect(try filters(of: request) == ["promotedObjectId": ["123456"], "promotedObjectType": ["APPSTORE_APP"], "queryType": ["SUGGESTION"]])
    }

    @Test func aCategorysQuestionIsForOneWholeWeek() throws {
        let week = AppleAdsWeek.latest(at: Date(timeIntervalSince1970: 1_798_800_000))
        let request = try #require(try AppleAdsRequest.mostSearched(in: .foodAndDrink, country: "us", week: week, accountID: 42, token: "t"))
        #expect(request.url?.absoluteString == "https://api.ads.apple.com/v1/insights/apps/search-term-popularity/query")
        #expect(try filters(of: request) == ["countryOrRegion": ["US"], "genre": ["FOOD_DRINK"]])
        let body = try body(of: request)
        #expect(body["timeRange"] as? [String: String] == [
            "start": "2026-12-20", "end": "2026-12-26", "timeZone": "UTC", "granularity": "WEEKLY_SUN_SAT",
        ])
        #expect(body["sorting"] as? [[String: String]] == [["field": "searchPopularity1to100", "order": "DESC"]])
    }
}
