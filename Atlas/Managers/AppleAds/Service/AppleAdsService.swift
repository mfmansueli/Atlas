//
//  AppleAdsService.swift
//  Atlas
//

import Foundation

/// What Atlas reads from Apple Ads: the accounts, the popularity of words,
/// and ideas for the keywords. There's nothing here to make or change an
/// ad, and there won't be.
protocol AppleAdsService: Sendable {
    /// The accounts the key can read, in Apple's order.
    func accounts(for credentials: AppleAdsCredentials) async throws(AppleAdsError) -> [AppleAdsAccount]

    /// The popularity of `words` in `country`, for the newest month Apple
    /// has.
    func popularity(of words: [String], in country: String, for connection: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsPopularity

    /// The words Apple suggests for the app (its Apple ID) in `country`.
    func ideas(for appID: String, in country: String, with connection: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea]

    /// The phrases Apple suggests for the app, whatever the country.
    func phrases(for appID: String, with connection: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea]

    /// The words people search most in a category, in the newest week Apple
    /// has.
    func mostSearched(in genre: AppleAdsGenre, country: String, with connection: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsMostSearched
}
