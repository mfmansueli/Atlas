//
//  AppleAdsIdea.swift
//  Atlas
//

import Foundation

/// A word or a phrase from Apple Ads, in the order Apple's own numbers give.
/// Apple scores a suggestion from 0 to 100 across every country at once, so
/// that number only orders the list: what Atlas shows is the country's score
/// (`AppleAdsPopularity`), the same in both tabs of Check Words.
/// https://developer.apple.com/documentation/apple-ads-platform-api/keywordsuggestion
struct AppleAdsIdea: Hashable, Sendable {
    let text: String
    let popularity: Int?
}
