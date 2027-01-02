//
//  AppleAdsIdeaAnswers.swift
//  Atlas
//

import Foundation

/// The ideas Apple Ads gave so far, in memory only, like the scores.
struct AppleAdsIdeaAnswers: Hashable, Sendable {
    /// An app's words in a country, or a category's.
    struct Place: Hashable, Sendable {
        let subject: String
        let country: String
    }

    var words: [Place: [AppleAdsIdea]] = [:]
    /// By the app's Apple ID.
    var phrases: [String: [AppleAdsIdea]] = [:]
    var mostSearched: [Place: AppleAdsMostSearched] = [:]
}
