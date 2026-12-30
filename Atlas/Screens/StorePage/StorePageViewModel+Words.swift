//
//  StorePageViewModel+Words.swift
//  Atlas
//

import Foundation

// Check Words: opening it, and the keywords it changes, one word at a time.
extension StorePageViewModel {
    /// Check Words… beside the Keywords field, on the next version.
    func openWords(_ place: WordsPlace) {
        tab = .next
        words = place
    }

    /// "‹ Store Page": back to the language the words are in.
    func closeWords() {
        guard let locale = words?.locale else { return }
        openEditor(locale, field: .keywords)
    }

    /// Adds `word` after the last one, for the next version.
    func addKeyword(_ word: String, in locale: StoreLocale) {
        changeKeywords(
            WordFit.adding(word, to: nextValue(.keywords, in: locale)), in: locale,
            toast: WordsViewModel.acceptedText(WordSwap(removed: [], added: [word])),
            undoName: String(localized: "Add Keyword", comment: "kind:menu-item · Edit → Undo")
        )
    }

    /// Takes every copy of `word` out, leaving the rest as typed.
    func removeKeyword(_ word: String, in locale: StoreLocale) {
        let key = StoreSearchQuery.key(word)
        let kept = nextValue(.keywords, in: locale).split(separator: ",").filter { StoreSearchQuery.key(String($0)) != key }
        changeKeywords(
            kept.joined(separator: ","), in: locale,
            toast: WordsViewModel.acceptedText(WordSwap(removed: [word], added: [])),
            undoName: String(localized: "Remove Keyword", comment: "kind:menu-item · Edit → Undo")
        )
    }

    /// One step with one undo, like accepting a suggestion: the first word
    /// changed starts the version, and undoing it leaves it unstarted.
    private func changeKeywords(_ keywords: String, in locale: StoreLocale, toast text: String, undoName: String) {
        guard var edited = nextListing, edited.canEdit(.keywords), isVersionEditable, edited.value(.keywords, in: locale) != keywords else { return }
        let key = ListingFieldKey(locale, .keywords)
        var undo = StorePageSuggestionUndo(drafts: [key: edited.draft(key)], review: suggestions.review)
        if context?.isNextStarted == false { undo.startedFrom = tab }
        edited.edit(.keywords, in: locale, to: keywords)
        commit(edited)
        suggestionUndo = undo
        addedLanguagesUndo = nil
        toast = ToastMessage(text: text, canUndo: true, actionTitle: String(localized: "Review & Push"))
        registerUndo(undo, name: undoName)
    }
}
