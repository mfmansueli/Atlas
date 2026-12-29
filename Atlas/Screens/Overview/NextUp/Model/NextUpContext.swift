//
//  NextUpContext.swift
//  Atlas
//

import Foundation

/// What every source of the list knows about the app.
struct NextUpContext: Hashable, Sendable {
    var appID: StoreApp.ID
    var appName: String
    /// The App Store page's primary language code, e.g. "en-US".
    var primaryLocale: String?
    var now: Date
    /// The version being prepared: "1.2.2".
    var version: String?
    /// The App Store page's texts per language code; nil where the page
    /// wasn't read (the menu bar).
    var texts: [String: [ListingField: String]]?

    /// Nil when the page wasn't read.
    func hasLanguage(_ code: String) -> Bool? {
        texts.map { $0[code] != nil }
    }

    func text(_ field: ListingField, in code: String) -> String? {
        texts?[code]?[field]
    }
}
