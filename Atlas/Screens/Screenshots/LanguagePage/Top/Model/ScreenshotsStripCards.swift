//
//  ScreenshotsStripCards.swift
//  Atlas
//

import Foundation

/// Screenshots' language strip as cards (board 93A, README-DS §17): All
/// Languages first, with the total suggested ("8 suggested", else "Side by
/// side"), then each language in the page's order with its state: "2
/// suggested" in purple, "3 not pushed" in the accent, "Uses English (U.S.)"
/// or "Live".
enum ScreenshotsStripCards {
    static var allLanguagesTitle: String {
        String(localized: "All Languages", comment: "kind:label · Screenshots' language strip, the card that shows every language")
    }

    static func items(languages: [ScreenshotsStripLanguage], primaryName: String) -> [PageCardItem<ScreenshotsStripCard>] {
        let total = languages.reduce(0) { $0 + $1.suggested }
        let all = allLanguagesStatus(suggested: total)
        let first = PageCardItem<ScreenshotsStripCard>(
            id: .allLanguages, title: allLanguagesTitle, systemImage: "globe", status: all.text, tone: all.tone,
            identifier: ScreenshotsStripCard.allLanguages.identifier
        )
        return [first] + languages.map { language in
            let card = ScreenshotsStripCard.language(language.locale)
            let state = status(of: language, primaryName: primaryName)
            return PageCardItem(
                id: card, title: language.locale.name, systemImage: "globe", status: state.text, tone: state.tone,
                identifier: card.identifier, regionCode: language.locale.regionCode
            )
        }
    }

    /// "8 suggested" while captions wait in any language, else "Side by
    /// side".
    static func allLanguagesStatus(suggested: Int) -> ScreenshotsStripStatus {
        guard suggested > 0 else {
            return ScreenshotsStripStatus(
                text: String(localized: "Side by side", comment: "kind:status · Screenshots' All Languages card, nothing suggested"),
                tone: .neutral
            )
        }
        return ScreenshotsStripStatus(
            text: String(localized: "\(suggested) suggested", comment: "kind:status · Screenshots' language strip, captions suggested"),
            tone: .ai
        )
    }

    /// Suggestions first, then what waits for a push, then where its
    /// screenshots come from.
    static func status(of language: ScreenshotsStripLanguage, primaryName: String) -> ScreenshotsStripStatus {
        if language.suggested > 0 {
            return ScreenshotsStripStatus(
                text: String(localized: "\(language.suggested) suggested", comment: "kind:status · Screenshots' language strip, captions suggested"),
                tone: .ai
            )
        }
        if language.notPushed > 0 {
            return ScreenshotsStripStatus(
                text: String(localized: "\(language.notPushed) not pushed", comment: "kind:status · Screenshots' language strip, changes waiting in Review & Push"),
                tone: .accent
            )
        }
        if language.usesPrimary {
            return ScreenshotsStripStatus(
                text: String(localized: "Uses \(primaryName)", comment: "kind:status · Screenshots' language strip, a language showing the primary language's screenshots"),
                tone: .neutral
            )
        }
        return ScreenshotsStripStatus(
            text: String(localized: "Live", comment: "kind:status · Screenshots' language strip, on the App Store as it is"),
            tone: .neutral
        )
    }
}
