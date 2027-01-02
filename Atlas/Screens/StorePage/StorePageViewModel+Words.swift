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
        addKeywords([word], in: locale)
    }

    /// The same for the words a phrase still needs, in one change.
    func addKeywords(_ words: [String], in locale: StoreLocale) {
        guard !words.isEmpty else { return }
        changeKeywords(
            words.reduce(nextValue(.keywords, in: locale)) { WordFit.adding($1, to: $0) }, in: locale,
            toast: WordsViewModel.acceptedText(WordSwap(removed: [], added: words)),
            undoName: words.count == 1
                ? String(localized: "Add Keyword", comment: "kind:menu-item · Edit → Undo")
                : String(localized: "Add Keywords", comment: "kind:menu-item · Edit → Undo")
        )
    }

    /// Takes `word` out and adds `words` after the last one: one change in
    /// Review & Push, with one undo.
    func swapKeyword(_ word: String, for words: [String], in locale: StoreLocale) {
        guard !words.isEmpty else { return }
        let kept = WordFit.removing(word, from: nextValue(.keywords, in: locale))
        changeKeywords(
            words.reduce(kept) { WordFit.adding($1, to: $0) }, in: locale,
            toast: WordsViewModel.acceptedText(WordSwap(removed: [word], added: words)),
            undoName: String(localized: "Swap Keywords", comment: "kind:menu-item · Edit → Undo")
        )
    }

    /// Takes every copy of `word` out, leaving the rest as typed.
    func removeKeyword(_ word: String, in locale: StoreLocale) {
        changeKeywords(
            WordFit.removing(word, from: nextValue(.keywords, in: locale)), in: locale,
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
