//
//  StoreArtworkState+EveryLanguage.swift
//  Atlas
//

import Foundation

/// How "In every language" (board 94) names a language's header or search
/// artwork: "Own header" or "Own artwork" when it's live, the pending states
/// as the pills say them, and for none only "None" (search adds that it
/// shows screenshots 1–3). Apple doesn't document what a language without
/// its own header shows, so Atlas promises nothing more.
extension StoreArtworkState {
    func everyLanguageTitle(for place: StoreArtworkPlace) -> String {
        switch (self, place) {
        case (.live, .header): String(localized: "Own header", comment: "kind:status · Header and Search, In every language")
        case (.live, .search): String(localized: "Own artwork", comment: "kind:status · Header and Search, In every language")
        case (.none, .header): String(localized: "None", comment: "kind:status · Header and Search, In every language")
        case (.none, .search): String(localized: "None · screenshots 1–3", comment: "kind:status · Header and Search, In every language")
        case (.new, _), (.replaced, _), (.willBeDeleted, _): title(for: place)
        }
    }
}
