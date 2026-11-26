//
//  StoreArtworkCopyLanguage.swift
//  Atlas
//

import Foundation

/// One language in "Use the … Artwork in Other Languages": whether it gets
/// the copy, and what it shows now ("Has both", "No header", "No search
/// artwork", "Has neither").
struct StoreArtworkCopyLanguage: Hashable, Identifiable {
    let locale: StoreLocale
    /// Its header shows on the App Store after the next push.
    let hasHeader: Bool
    let hasSearch: Bool
    var isChecked: Bool

    var id: String { locale.code }

    func has(_ place: StoreArtworkPlace) -> Bool {
        place == .header ? hasHeader : hasSearch
    }

    var nowTitle: String {
        switch (hasHeader, hasSearch) {
        case (true, true): String(localized: "Has both", comment: "kind:status · Copy artwork sheet")
        case (true, false): String(localized: "No search artwork", comment: "kind:status · Copy artwork sheet")
        case (false, true): String(localized: "No header", comment: "kind:status · Copy artwork sheet")
        case (false, false): String(localized: "Has neither", comment: "kind:status · Copy artwork sheet")
        }
    }

    /// "French, Has neither, checked".
    var accessibilityLabel: String {
        [locale.name, nowTitle].joined(separator: ", ")
    }
}
