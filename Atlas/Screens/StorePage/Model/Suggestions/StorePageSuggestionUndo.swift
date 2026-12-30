//
//  StorePageSuggestionUndo.swift
//  Atlas
//

import Foundation

/// What accepting a batch of suggestions changed, so its Undo (the toast's,
/// or Edit → Undo) puts it back: each touched field as it was, and the
/// decisions about suggestions before the batch, and the suggested
/// languages accepting added.
struct StorePageSuggestionUndo: Hashable, Sendable {
    var drafts: [ListingFieldKey: ListingFieldDraft]
    var review: SuggestionReviewState
    var addedLocales: [StoreLocale] = []
    /// The tab the batch was accepted from, when it started the next
    /// version: undoing it leaves the version unstarted again. Nil when the
    /// version was already being written.
    var startedFrom: StoreVersionTab?
}
