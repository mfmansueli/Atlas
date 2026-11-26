//
//  StoreArtworkLanguageRow.swift
//  Atlas
//

import Foundation

/// One row of "In every language" on Header and Search (board 94): a
/// language, the state of its header and of its search results artwork,
/// and whether it's the language shown above (highlighted, "Shown above")
/// or one to open.
struct StoreArtworkLanguageRow: Hashable, Identifiable {
    let locale: StoreLocale
    let header: StoreArtworkState
    let search: StoreArtworkState
    /// The language open at the top of the tab.
    let isOpen: Bool

    var id: String { locale.code }

    func state(_ place: StoreArtworkPlace) -> StoreArtworkState {
        place == .header ? header : search
    }

    /// "Own header", "New · not pushed", "None"…
    var headerTitle: String { header.everyLanguageTitle(for: .header) }
    /// "Own artwork", "None · screenshots 1–3"…
    var searchTitle: String { search.everyLanguageTitle(for: .search) }

    /// "German. Header: Own header. Search results: None · screenshots 1–3.
    /// Shown above."
    var accessibilityLabel: String {
        let header = String(localized: "Header: \(headerTitle)", comment: "kind:label · VoiceOver, In every language")
        let search = String(localized: "Search results: \(searchTitle)", comment: "kind:label · VoiceOver, In every language")
        var parts = [locale.name, header, search]
        if isOpen { parts.append(String(localized: "Shown above", comment: "kind:status · Header and Search, In every language")) }
        return parts.joined(separator: ". ")
    }

    /// Every language in `locales`' order, with the states `state` gives.
    static func rows(
        locales: [StoreLocale], open: StoreLocale?, state: (StoreArtworkPlace, String) -> StoreArtworkState
    ) -> [StoreArtworkLanguageRow] {
        locales.map { locale in
            StoreArtworkLanguageRow(
                locale: locale, header: state(.header, locale.code), search: state(.search, locale.code), isOpen: locale.code == open?.code
            )
        }
    }
}
