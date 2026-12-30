//
//  OverviewListingEditor.swift
//  Atlas
//

import Foundation

/// Writes the next version's texts from the Overview the way typing them
/// would: they wait in Review & Push, and Undo puts the queue back.
@MainActor
struct OverviewListingEditor {
    var app: StoreApp
    var changes: ChangeQueue
    var suggestions: FieldSuggestionStore
    /// The app's Store Page model, read when needed.
    var storePage: @MainActor () async -> StorePageViewModel?

    /// Edits `field` in `codes`; `value` gets the listing and the text as
    /// it is. Nil when the page can't be read or edited, or when nothing
    /// changes.
    func write(
        _ field: ListingField, in codes: [String], value: (StoreListing, String) -> String?
    ) async -> (count: Int, undo: SuggestionRunAcceptance.Undo)? {
        guard let model = await storePage(), var listing = model.nextListing, model.isVersionEditable, listing.canEdit(field) else { return nil }
        let before = Dictionary(uniqueKeysWithValues: changes.changes(for: app.id).map { ($0.id, $0) })
        var count = 0
        for locale in codes.compactMap({ code in listing.locales.first { $0.code == code } }) {
            let current = listing.value(field, in: locale)
            guard let new = value(listing, current), !new.isEmpty, new != current else { continue }
            listing.edit(field, in: locale, to: new)
            count += 1
        }
        guard count > 0 else { return nil }
        model.commit(listing)
        var undo = SuggestionRunAcceptance.Undo(review: suggestions.review)
        for change in changes.changes(for: app.id) where before[change.id] != change {
            undo.changes.updateValue(before[change.id], forKey: change.id)
        }
        return (count, undo)
    }
}
