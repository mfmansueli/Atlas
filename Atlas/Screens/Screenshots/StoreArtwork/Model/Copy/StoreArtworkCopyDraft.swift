//
//  StoreArtworkCopyDraft.swift
//  Atlas
//

import Foundation

/// "Use the English (U.S.) Artwork in Other Languages" (board 94) while
/// it's open: the language copied from, which of its header and search
/// results artwork go (only those it has), and the languages that get
/// them. Opened from Copy to Other Languages…, those missing any of the
/// source's artwork come checked; from Copy from English (U.S.)…, only the
/// open language.
struct StoreArtworkCopyDraft: Hashable, Identifiable {
    let id: UUID
    let source: StoreLocale
    /// The places the source shows artwork in, header first.
    let available: [StoreArtworkPlace]
    /// The checked places.
    var places: Set<StoreArtworkPlace>
    var languages: [StoreArtworkCopyLanguage]

    init(id: UUID = UUID(), source: StoreLocale, available: [StoreArtworkPlace], places: Set<StoreArtworkPlace>, languages: [StoreArtworkCopyLanguage]) {
        self.id = id
        self.source = source
        self.available = available
        self.places = places
        self.languages = languages
    }

    /// The sheet for `source` over `locales` (the source left out).
    /// `shows` says whether a language shows artwork in a place after the
    /// next push. `checking` checks only that language; nil checks those
    /// missing any of the source's artwork.
    static func make(
        source: StoreLocale, locales: [StoreLocale], shows: (StoreArtworkPlace, String) -> Bool, checking only: String? = nil
    ) -> StoreArtworkCopyDraft {
        let available = StoreArtworkPlace.allCases.filter { shows($0, source.code) }
        let languages = locales.filter { $0.code != source.code }.map { locale in
            let checked = only.map { $0 == locale.code } ?? available.contains { !shows($0, locale.code) }
            return StoreArtworkCopyLanguage(
                locale: locale, hasHeader: shows(.header, locale.code), hasSearch: shows(.search, locale.code), isChecked: checked
            )
        }
        return StoreArtworkCopyDraft(source: source, available: available, places: Set(available), languages: languages)
    }

    // MARK: - Choices

    func isChecked(_ place: StoreArtworkPlace) -> Bool { places.contains(place) }

    mutating func toggle(_ place: StoreArtworkPlace) {
        guard available.contains(place) else { return }
        if places.contains(place) { places.remove(place) } else { places.insert(place) }
    }

    mutating func toggle(language code: String) {
        guard let index = languages.firstIndex(where: { $0.id == code }) else { return }
        languages[index].isChecked.toggle()
    }

    /// The checked places, header first.
    var copiedPlaces: [StoreArtworkPlace] { available.filter(places.contains) }
    var checkedLocales: [StoreLocale] { languages.filter(\.isChecked).map(\.locale) }
    var checkedCount: Int { languages.count(where: \.isChecked) }
    var canCopy: Bool { checkedCount > 0 && !copiedPlaces.isEmpty }

    // MARK: - Words

    /// "Use the English (U.S.) Artwork in Other Languages".
    var title: String {
        String(localized: "Use the \(source.name) Artwork in Other Languages", comment: "kind:sheet-title · Copy artwork sheet")
    }

    var message: String {
        String(
            localized: """
            Each language gets its own copy, so you can replace one later. \
            Copies wait in Review & Push; the App Store doesn’t change until you push.
            """,
            comment: "kind:label · Copy artwork sheet"
        )
    }

    /// "3 languages selected".
    var summary: String {
        checkedCount == 1
            ? String(localized: "1 language selected", comment: "kind:label · Copy artwork sheet footer")
            : String(localized: "\(checkedCount) languages selected", comment: "kind:label · Copy artwork sheet footer")
    }

    /// "Copy to 3 Languages".
    var copyTitle: String {
        checkedCount == 1
            ? String(localized: "Copy to 1 Language", comment: "kind:button · Copy artwork sheet")
            : String(localized: "Copy to \(checkedCount) Languages", comment: "kind:button · Copy artwork sheet")
    }
}
