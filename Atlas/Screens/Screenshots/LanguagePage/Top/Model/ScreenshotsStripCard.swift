//
//  ScreenshotsStripCard.swift
//  Atlas
//

import Foundation

/// A card of Screenshots' language strip (board 93A): All Languages, or
/// one language.
enum ScreenshotsStripCard: Hashable, Sendable {
    case allLanguages
    case language(StoreLocale)

    /// The accessibility identifier's last part: "all" or the locale's
    /// code ("screenshots.strip.de-DE").
    var identifier: String {
        switch self {
        case .allLanguages: "all"
        case let .language(locale): locale.code
        }
    }
}
