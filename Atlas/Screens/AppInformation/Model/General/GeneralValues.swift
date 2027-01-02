//
//  GeneralValues.swift
//  Atlas
//

import Foundation

/// The General page's values: categories, content rights and streamlined
/// purchasing for the whole app, copyright and release for one version. Both App Store Connect's
/// values and the ones shown with pending changes on top.
struct GeneralValues: Hashable, Sendable {
    /// Category IDs, e.g. `LIFESTYLE`; nil when not chosen.
    var primaryCategory: String?
    var secondaryCategory: String?
    /// Up to two Games subcategory IDs, for a game.
    var gamesSubcategories: [String] = []
    /// Up to two Games subcategory IDs for the secondary category, while
    /// it's Games.
    var secondaryGamesSubcategories: [String] = []
    var contentRights: ContentRights?
    /// "I have the rights to use it": asked when the app uses third-party
    /// content. App Store Connect only stores the answer above, so a
    /// queued Yes waits for this before it can be pushed.
    var rightsConfirmed = false
    var copyright = ""
    var release: ReleaseOption?
    var earliestReleaseDate: Date?
    /// The app's `streamlinedPurchasingEnabled`: whether people buy the
    /// subscriptions the App Store shows right there, or in the app. Nil
    /// when App Store Connect didn't say: on, as Apple starts every app.
    var streamlinedPurchasing: Bool?

    var usesStreamlinedPurchasing: Bool { streamlinedPurchasing ?? true }

    var isGame: Bool { primaryCategory == AppCategory.gamesID }
    /// Games is the secondary category: it takes subcategories of its own.
    var isSecondaryGame: Bool { secondaryCategory == AppCategory.gamesID }

    /// The page strip's line: "Lifestyle · Health & Fitness".
    var categorySummary: String {
        [primaryCategory, secondaryCategory].compactMap(\.self).map { AppCategory.name(for: $0) }.joined(separator: " · ")
    }
}
