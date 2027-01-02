//
//  AppleAdsRequest.swift
//  Atlas
//

import Foundation

/// The requests Atlas makes to the Apple Ads Platform API, all of them:
/// a token, the accounts, the popularity of some words, the words and
/// phrases Apple suggests for an app, and a category's most searched words.
/// https://developer.apple.com/documentation/apple-ads-platform-api
enum AppleAdsRequest {
    static let tokenURL = URL(string: "https://appleid.apple.com/auth/oauth2/token")
    static let apiURL = URL(string: "https://api.ads.apple.com/v1")
    static let scope = "searchadsorg"
    /// The field with a score across the whole App Store of a country.
    static let scoreField = "searchPopularity1to100"
    /// The most Apple gives at once. Plenty for one listing's words and an
    /// app's ideas: there's a row per word, month and genre.
    static let pageSize = 5000
    /// The words and the phrases asked for at once.
    static let ideasPageSize = 100
    static let phrasesPageSize = 20
    /// The most searched words shown for a category, with room for the rows
    /// that repeat one.
    static let mostSearchedPageSize = 20

    /// A form, as Apple's OAuth guide asks. The secret goes in the body, so
    /// no log of addresses has it.
    static func token(clientID: String, secret: String) -> URLRequest? {
        guard let tokenURL else { return nil }
        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "grant_type", value: "client_credentials"),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "client_secret", value: secret),
            URLQueryItem(name: "scope", value: scope),
        ]
        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data((form.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").utf8)
        return request
    }

    /// `GET /v1/acls`: the accounts and the user's roles in each.
    static func accounts(token: String) -> URLRequest? {
        guard let url = apiURL?.appending(path: "acls") else { return nil }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    /// `POST /v1/insights/apps/search-term-popularity/query`: a question,
    /// though it's a POST. It asks for the last two months, in case the
    /// newest one is late.
    static func popularity(of words: [String], in country: String, accountID: Int64, token: String, latest: AppleAdsMonth) throws -> URLRequest? {
        try question(popularityPath, accountID: accountID, token: token, body: PopularityQuery(
            fields: [scoreField],
            filters: [
                Filter(field: "countryOrRegion", operator: "IN", value: [country.uppercased()]),
                Filter(field: "searchTerm", operator: "IN", value: words),
            ],
            timeRange: TimeRange(start: latest.previous.firstDay, end: latest.lastDay, granularity: "MONTHLY"),
            pagination: Pagination(pageSize: pageSize)
        ))
    }

    /// The same question for a whole category, in one week: its words with
    /// the highest score across the country first.
    static func mostSearched(
        in genre: AppleAdsGenre, country: String, week: AppleAdsWeek, accountID: Int64, token: String
    ) throws -> URLRequest? {
        try question(popularityPath, accountID: accountID, token: token, body: PopularityQuery(
            fields: [scoreField],
            filters: [
                Filter(field: "countryOrRegion", operator: "IN", value: [country.uppercased()]),
                Filter(field: "genre", operator: "IN", value: [genre.rawValue]),
            ],
            timeRange: TimeRange(start: week.firstDay, end: week.lastDay, granularity: "WEEKLY_SUN_SAT"),
            sorting: [Sorting(field: scoreField, order: "DESC")],
            pagination: Pagination(pageSize: mostSearchedPageSize)
        ))
    }

    /// `POST /v1/suggestions/keywords/query`: the words Apple suggests for
    /// the app in a country. Without an order, since Apple's page and its
    /// API don't agree on which it takes: Atlas orders them itself.
    /// https://developer.apple.com/documentation/apple-ads-platform-api/query-keyword-suggestions
    static func ideas(for appID: String, in country: String, accountID: Int64, token: String) throws -> URLRequest? {
        try question("suggestions/keywords/query", accountID: accountID, token: token, body: SuggestionsQuery(
            filters: appFilters(appID) + [Filter(field: "countriesOrRegions", operator: "IN", value: [country.uppercased()])],
            pagination: Pagination(pageSize: ideasPageSize)
        ))
    }

    /// `POST /v1/suggestions/phrases/query`: the phrases Apple suggests for
    /// the app. Apple has no country or language for them.
    /// https://developer.apple.com/documentation/apple-ads-platform-api/query-phrase-suggestions
    static func phrases(for appID: String, accountID: Int64, token: String) throws -> URLRequest? {
        try question("suggestions/phrases/query", accountID: accountID, token: token, body: SuggestionsQuery(
            filters: appFilters(appID) + [Filter(field: "queryType", operator: "EQUALS", value: ["SUGGESTION"])],
            pagination: Pagination(pageSize: phrasesPageSize)
        ))
    }

    private static let popularityPath = "insights/apps/search-term-popularity/query"

    private static func appFilters(_ appID: String) -> [Filter] {
        [
            Filter(field: "promotedObjectId", operator: "EQUALS", value: [appID]),
            Filter(field: "promotedObjectType", operator: "EQUALS", value: ["APPSTORE_APP"]),
        ]
    }

    /// Every question is a POST with its filters in the body; none changes
    /// anything in Apple Ads.
    private static func question(_ path: String, accountID: Int64, token: String, body: some Encodable) throws -> URLRequest? {
        guard let url = apiURL?.appending(path: path) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("adAccountId=\(accountID)", forHTTPHeaderField: "X-AP-Context")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        request.httpBody = try encoder.encode(body)
        return request
    }

    private struct PopularityQuery: Encodable {
        var fields: [String]
        var filters: [Filter]
        var timeRange: TimeRange
        var sorting: [Sorting]?
        var pagination: Pagination
    }

    private struct SuggestionsQuery: Encodable {
        var filters: [Filter]
        var pagination: Pagination
    }

    private struct Sorting: Encodable {
        var field: String
        var order: String
    }

    private struct Filter: Encodable {
        var field: String
        var `operator`: String
        var value: [String]
    }

    private struct TimeRange: Encodable {
        var start: String
        var end: String
        var timeZone = "UTC"
        var granularity: String
    }

    private struct Pagination: Encodable {
        var offset = 0
        var pageSize: Int
    }
}
