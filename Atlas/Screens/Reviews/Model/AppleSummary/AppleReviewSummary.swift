//
//  AppleReviewSummary.swift
//  Atlas
//

import Foundation

/// What Apple says an app's reviews in one country have in common. Apple's
/// words, made with Apple's AI; Atlas only translates them.
struct AppleReviewSummary: Identifiable, Hashable, Codable, Sendable {
    var id: String
    /// ISO alpha-2 of the storefront, e.g. "DE".
    var territory: String
    /// `IOS`, `MAC_OS`, `TV_OS` or `VISION_OS`.
    var platform: String
    /// The locale Apple names, e.g. "de-DE".
    var locale: String
    /// The language it's written in, as read from its text ("de"); Apple's
    /// locale when that can't be told.
    var languageCode: String
    var text: String
    var date: Date
    /// In the app's language, made on this Mac; nil until then.
    var translation: String?

    /// The storefront's English name, or its code.
    var territoryName: String {
        TerritoryCatalog.standard.territory(alpha2: territory)?.name ?? territory
    }
}
