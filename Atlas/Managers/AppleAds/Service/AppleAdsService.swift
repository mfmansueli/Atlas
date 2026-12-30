//
//  AppleAdsService.swift
//  Atlas
//

import Foundation

/// The two things Atlas reads from Apple Ads. There's nothing here to make
/// or change an ad, and there won't be.
protocol AppleAdsService: Sendable {
    /// The accounts the key can read, in Apple's order.
    func accounts(for credentials: AppleAdsCredentials) async throws(AppleAdsError) -> [AppleAdsAccount]

    /// The popularity of `words` in `country`, for the newest month Apple
    /// has.
    func popularity(of words: [String], in country: String, for connection: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsPopularity
}
