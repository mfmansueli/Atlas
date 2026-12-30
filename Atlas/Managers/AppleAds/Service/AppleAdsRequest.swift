//
//  AppleAdsRequest.swift
//  Atlas
//

import Foundation

/// The requests Atlas makes to the Apple Ads Platform API, all of them:
/// a token, the accounts, and the popularity of some words.
/// https://developer.apple.com/documentation/apple-ads-platform-api
enum AppleAdsRequest {
    static let tokenURL = URL(string: "https://appleid.apple.com/auth/oauth2/token")
    static let apiURL = URL(string: "https://api.ads.apple.com/v1")
    static let scope = "searchadsorg"
    /// The field with a score across the whole App Store of a country.
    static let scoreField = "searchPopularity1to100"
    /// Plenty for one listing's words: Apple gives a row per word, month
    /// and genre.
    static let pageSize = 1000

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
        guard let url = apiURL?.appending(path: "insights/apps/search-term-popularity/query") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("adAccountId=\(accountID)", forHTTPHeaderField: "X-AP-Context")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        request.httpBody = try encoder.encode(PopularityQuery(
            fields: [scoreField],
            filters: [
                Filter(field: "countryOrRegion", operator: "IN", value: [country.uppercased()]),
                Filter(field: "searchTerm", operator: "IN", value: words),
            ],
            timeRange: TimeRange(start: latest.previous.firstDay, end: latest.lastDay),
            pagination: Pagination(pageSize: pageSize)
        ))
        return request
    }

    private struct PopularityQuery: Encodable {
        var fields: [String]
        var filters: [Filter]
        var timeRange: TimeRange
        var pagination: Pagination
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
        var granularity = "MONTHLY"
    }

    private struct Pagination: Encodable {
        var offset = 0
        var pageSize: Int
    }
}
