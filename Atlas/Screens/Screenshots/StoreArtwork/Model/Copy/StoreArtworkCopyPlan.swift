//
//  StoreArtworkCopyPlan.swift
//  Atlas
//

import Foundation

/// What Copy to N Languages writes: in each checked language, each checked
/// place becomes New · not pushed where nothing is live, or Replaced · not
/// pushed where something is. The source never copies onto itself. The
/// toast says how many languages got it.
struct StoreArtworkCopyPlan: Hashable {
    /// One place in one language.
    struct Entry: Hashable {
        let locale: String
        let place: StoreArtworkPlace
        /// `.new` or `.replaced`.
        let state: StoreArtworkState
    }

    let sourceName: String
    let entries: [Entry]

    /// `places`: the checked places the source has a file for. `isLive`
    /// says whether App Store Connect shows something in a place now.
    init(draft: StoreArtworkCopyDraft, places: [StoreArtworkPlace]? = nil, isLive: (StoreArtworkPlace, String) -> Bool) {
        sourceName = draft.source.name
        let copied = (places ?? draft.copiedPlaces).filter(draft.copiedPlaces.contains)
        entries = draft.checkedLocales.filter { $0.code != draft.source.code }.flatMap { locale in
            copied.map { place in Entry(locale: locale.code, place: place, state: isLive(place, locale.code) ? .replaced : .new) }
        }
    }

    /// The languages that get a copy, in the sheet's order.
    var locales: [String] {
        var seen: Set<String> = []
        return entries.map(\.locale).filter { seen.insert($0).inserted }
    }

    var isEmpty: Bool { entries.isEmpty }

    func state(_ place: StoreArtworkPlace, locale: String) -> StoreArtworkState? {
        entries.first { $0.place == place && $0.locale == locale }?.state
    }

    /// "Copied the English (U.S.) artwork to 3 languages. It’s in Review &
    /// Push."
    var toast: String {
        locales.count == 1
            ? String(localized: "Copied the \(sourceName) artwork to 1 language. It’s in Review & Push.", comment: "kind:toast")
            : String(localized: "Copied the \(sourceName) artwork to \(locales.count) languages. It’s in Review & Push.", comment: "kind:toast")
    }

    /// The chip that flies to Review & Push: "Artwork in 3 languages".
    var flightLabel: String {
        locales.count == 1
            ? String(localized: "Artwork in 1 language", comment: "kind:label · Sent to Review & Push chip")
            : String(localized: "Artwork in \(locales.count) languages", comment: "kind:label · Sent to Review & Push chip")
    }
}
