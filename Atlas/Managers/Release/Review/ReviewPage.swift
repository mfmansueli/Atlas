//
//  ReviewPage.swift
//  Atlas
//

import Foundation

/// A custom product page's version that can go to App Review.
struct ReviewPage: Hashable, Sendable {
    var id: String
    var name: String
    var versionID: String
    var wasRejected = false
    /// Nil until read.
    var languages: Int?
    /// Its own screenshots, in every language; nil until read.
    var screenshots: Int?
}
