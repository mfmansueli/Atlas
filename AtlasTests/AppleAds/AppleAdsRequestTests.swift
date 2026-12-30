//
//  AppleAdsRequestTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The only requests Atlas makes to Apple Ads: a token, the accounts and
/// the popularity. None can change anything there.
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
}
