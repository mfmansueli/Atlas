//
//  StorePageViewModel+Suggestions.swift
//  Atlas
//

import Foundation

// Field suggestions go to the next version, started or not: the built-in
// checks run on its listing, and everything open shows under its field in
// the editor. Accepting the first one starts the version; accepting goes
// through `ListingFieldDraft.acceptSuggestion`, so the change is tagged with
// who suggested it until it's pushed or edited.
extension StorePageViewModel {
    /// Suggestions can be shown and accepted. While Apple has the next
    /// version they wait: `waitingSuggestionCount` says how many.
    var tracksSuggestions: Bool { isVersionEditable }

    /// The suggestions that come back when the version can change again, as
    /// `totalSuggestionCount` will count them: "4 suggestions wait until
    /// then."
    var waitingSuggestionCount: Int {
        guard context?.suggestionsWait == true, let nextListing else { return 0 }
        return editorLocales.reduce(0) { count, locale in
            count + nextListing.fields.count { field in
                suggestions.heldBack(for: .storePage(locale, field), appID: app.id, currentValue: nextListing.value(field, in: locale)) != nil
            }
        }
    }

    /// The first read is on its way and Atlas's own checks never ran for
    /// this app: a count now would be another one once they have.
    var isCheckingSuggestions: Bool {
        pages == nil && errorMessage == nil && !suggestions.hasChecked(.storePage, for: app.id)
    }

    /// Reruns the built-in checks and forgets who suggested values that
    /// went out or were put back. Languages suggested from the project are
    /// checked as if added, so their empty URLs get suggestions too. The
    /// checks run while Apple has the version too, for the count of what
    /// waits; showing and accepting stay for when it can change.
    func refreshSuggestions() {
        guard let context, let listing = nextListing else { return }
        var checked = listing
        for locale in pendingLocales {
            checked.addLocale(locale)
        }
        let shownScopes = checked.displayLocales.map { SuggestionScope.storePage($0) }
        let scopes = Set(suggestions.all(for: app.id, area: .storePage).map(\.target.scope)).union(shownScopes)
        let builtIn = StorePageBuiltInSuggestions.suggestions(for: checked, appID: app.id, checksKeywords: checksRepeatedWords, waits: context.suggestionsWait)
        suggestions.setBuiltIn(builtIn, appID: app.id, scopes: scopes)
        guard tracksSuggestions else { return }
        // A pushed text that isn't out yet can still be undone, so it keeps
        // the suggestion it came from until the App Store says the same.
        let changed = listing.displayLocales.flatMap { locale in
            listing.fields.filter { listing.draft($0, in: locale).isPending || differsFromLive($0, in: locale) }.map { SuggestionTarget.storePage(locale, $0) }
        }
        suggestions.pruneProvenance(appID: app.id, area: .storePage, keeping: Set(changed))
        suggestions.noteShown(editorLocales.flatMap { visibleSuggestions(in: $0, filter: .all) }, appID: app.id, area: .storePage)
    }

    // MARK: - Reading

    /// The suggestion under a field: the newest open one the filter shows,
    /// unless the field already holds it. A language suggested from the
    /// project shows its suggestions before it's added.
    func shownSuggestion(_ field: ListingField, in locale: StoreLocale, filter: SuggestionSourceFilter? = nil) -> FieldSuggestion? {
        guard tracksSuggestions, let nextListing, nextListing.canEdit(field), nextListing.contains(locale) || isPendingLanguage(locale) else { return nil }
        return suggestions.shown(
            for: .storePage(locale, field), appID: app.id, currentValue: nextListing.value(field, in: locale), filter: filter ?? suggestionFilter
        )
    }

    /// "Accepted Claude Code’s suggestion." under a field of the next
    /// version, until its text is out.
    func provenance(_ field: ListingField, in locale: StoreLocale) -> SuggestionProvenance? {
        guard tracksSuggestions, nextListing?.draft(field, in: locale).isPending == true || differsFromLive(field, in: locale) else { return nil }
        return suggestions.provenance(for: .storePage(locale, field), appID: app.id)
    }

    /// One per field: what Accept All takes in `locale`.
    func visibleSuggestions(in locale: StoreLocale, filter: SuggestionSourceFilter? = nil) -> [FieldSuggestion] {
        (nextListing?.fields ?? []).compactMap { shownSuggestion($0, in: locale, filter: filter) }
    }

    /// The purple count next to a language in the picker.
    func suggestionCount(in locale: StoreLocale) -> Int {
        visibleSuggestions(in: locale, filter: .all).count
    }

    /// Every language's open suggestions, for the action bar.
    var totalSuggestionCount: Int {
        editorLocales.reduce(0) { $0 + suggestionCount(in: $1) }
    }

    /// The shown version's fields, or on Next Version only those with a
    /// suggestion or a change when the bar's checkbox is on.
    func editorFields(in locale: StoreLocale) -> [ListingField] {
        let fields = listing?.fields ?? []
        guard showsOnlySuggestedFields, tab == .next else { return fields }
        return fields.filter { shownSuggestion($0, in: locale) != nil || draft($0, in: locale).isPending || isComing($0, in: locale) }
    }

    // MARK: - Suggest Everything

    /// Suggest Everything for this app, while it receives.
    var suggestionRun: SuggestionRun? {
        guard let run = suggestions.run, run.appID == app.id, run.isRunning else { return nil }
        return run
    }

    /// The run still owes this field a suggestion: its striped placeholder.
    func isComing(_ field: ListingField, in locale: StoreLocale) -> Bool {
        suggestionRun?.isComing(.storePage(locale, field)) == true
    }

    /// Next to a language: how many the run still owes it.
    func comingCount(in locale: StoreLocale) -> Int {
        suggestionRun?.comingCount(in: [.storePage(locale)]) ?? 0
    }

    func suggestionBar(for locale: StoreLocale, assistant: String?) -> SuggestionBarModel {
        let scope = SuggestionScope.storePage(locale)
        let all = suggestions.all(for: app.id, scope: scope)
        let provenanceCount = (nextListing?.fields ?? []).count { provenance($0, in: locale) != nil }
        var counts: [SuggestionSourceFilter: Int] = [:]
        for filter in SuggestionSourceFilter.allCases where filter != .all {
            counts[filter] = visibleSuggestions(in: locale, filter: filter).count
        }
        let everywhere = editorLocales.reduce(0) { $0 + visibleSuggestions(in: $1).count }
        return SuggestionBarModel(
            openCount: visibleSuggestions(in: locale, filter: .all).count,
            totalCount: all.count + provenanceCount,
            countsBySource: counts,
            assistantName: assistant ?? all.lazy.compactMap(\.source.assistantName).first,
            filter: suggestionFilter,
            dismissedCount: all.count(where: suggestions.isDismissed),
            everywhereCount: everywhere
        )
    }

    /// Under a suggestion: "75 / 100 characters · frees 13", "29 / 30
    /// characters", "1,204 characters"; nil for URLs.
    func suggestionMeta(_ suggestion: FieldSuggestion) -> String? {
        guard let (field, locale) = storeField(of: suggestion), let limit = field.limit else { return nil }
        let suggested = limit.count(suggestion.value)
        switch limit.unit {
        case .codeUnits, .bytes:
            let current = limit.count(nextValue(field, in: locale))
            let change = current >= suggested
                ? String(localized: "frees \(current - suggested)")
                : String(localized: "uses \(suggested - current) more")
            return String(
                localized: "\(suggested.formatted()) / \(limit.maximum.formatted()) \(limit.unit.name) · \(change)",
                comment: "kind:caption · suggested keywords: length, limit, characters or bytes, and what they free or use"
            )
        case .characters where limit.maximum <= 170:
            return String(localized: "\(suggested.formatted()) / \(limit.maximum.formatted()) characters")
        case .characters:
            return String(localized: "\(suggested.formatted()) characters")
        }
    }

    /// "Lumen 1.4" and the primary language, for the Ask prompt.
    func suggestionPrompt() -> String {
        SuggestionPrompt.text(
            for: .storePage,
            app: app.name,
            version: context?.nextNumber,
            primaryLanguage: nextListing?.primaryLocale.name
        )
    }

    // MARK: - Deciding

    func acceptSuggestion(_ suggestion: FieldSuggestion) {
        guard let (field, _) = storeField(of: suggestion) else { return }
        accept([suggestion], toast: String(localized: "Accepted \(field.title), waiting in Review & Push."))
    }

    /// "Use and Edit": the value goes in and the field takes focus.
    func useAndEditSuggestion(_ suggestion: FieldSuggestion) {
        guard let (field, locale) = storeField(of: suggestion) else { return }
        accept(
            [suggestion],
            isForEditing: true,
            toast: String(localized: "Copied into the field. Your edit goes to Review & Push."),
            offersReview: false
        )
        focusRequest = ListingFieldKey(locale, field)
    }

    func dismissSuggestion(_ suggestion: FieldSuggestion) {
        suggestions.dismiss([suggestion.id])
        toast = ToastMessage(text: String(localized: "Dismissed. It won’t come back unless the text changes."))
    }

    /// "Accept n in English": what the filter shows in `locale`.
    func acceptAllSuggestions(in locale: StoreLocale) {
        let batch = visibleSuggestions(in: locale)
        let name = LanguageBarModel.shortName(locale)
        let text = batch.count == 1
            ? String(localized: "Accepted 1 in \(name), waiting in Review & Push.")
            : String(localized: "Accepted \(batch.count) in \(name), waiting in Review & Push.")
        accept(batch, toast: text)
    }

    /// "Dismiss All": what the filter shows in `locale`.
    func dismissAllSuggestions(in locale: StoreLocale) {
        suggestions.dismiss(visibleSuggestions(in: locale).map(\.id))
    }

    /// "Restore n Dismissed".
    func restoreDismissedSuggestions(in locale: StoreLocale) {
        let dismissed = suggestions.all(for: app.id, scope: .storePage(locale)).filter(suggestions.isDismissed)
        suggestions.restore(dismissed.map(\.id))
    }

    /// The provenance line's Undo: the field goes back to what it held
    /// before, and the suggestion is open again.
    func undoSuggestion(_ field: ListingField, in locale: StoreLocale) {
        guard var edited = nextListing, let provenance = suggestions.undoAcceptance(of: .storePage(locale, field), appID: app.id) else { return }
        edited.update(field, in: locale) { draft in
            if provenance.previousValue == draft.remote { draft.discard() } else { draft.edit(provenance.previousValue) }
        }
        commit(edited, replacing: [ListingFieldKey(locale, field)])
    }

    /// The toast's Undo, or Edit → Undo: the batch's fields and decisions
    /// as they were.
    func undoSuggestionBatch(_ undo: StorePageSuggestionUndo) {
        guard var edited = nextListing else { return }
        for (key, draft) in undo.drafts {
            edited.update(key.field, in: key.locale) { $0 = draft }
        }
        // A language the batch added goes back to being suggested.
        for locale in undo.addedLocales where !edited.fields.contains(where: { edited.draft($0, in: locale).isPending }) {
            edited.removeLocale(locale)
            forgetAdded(locale)
        }
        commit(edited, replacing: Array(undo.drafts.keys))
        suggestions.restoreReview(undo.review)
        if suggestionUndo == undo { suggestionUndo = nil }
        toast = nil
        if let startedFrom = undo.startedFrom { leaveUnstarted(on: startedFrom) }
    }

    /// The version a batch started is given up with it, unless something
    /// else was written for it or someone asked for it since.
    private func leaveUnstarted(on tab: StoreVersionTab) {
        guard let platform = pages?.platform, let draft = queue.draft(for: app.id, platform: platform),
              !draft.isRequested, queue.changes(waitingFor: draft).isEmpty else { return }
        discardNextVersion()
        self.tab = tab
    }

    /// The toast's Undo.
    func undoLastSuggestionBatch() {
        guard let suggestionUndo else { return }
        undoManager?.removeAllActions(withTarget: self)
        undoSuggestionBatch(suggestionUndo)
    }

    // MARK: - Committing

    /// Commits, first dropping the queued changes of `keys`, so a value
    /// that changes hands (yours ↔ an assistant's) replaces the old one
    /// instead of becoming a conflict.
    func commit(_ edited: StoreListing, replacing keys: some Sequence<ListingFieldKey>, on tab: StoreVersionTab = .next) {
        if let edition = tab == .live ? live : next {
            let builder = changeBuilder(for: edition)
            queue.discard(ids: keys.flatMap { [builder.changeID(for: $0), builder.newLocaleChangeID(for: $0.locale, at: $0.field.level)] })
        }
        commit(edited, on: tab)
    }

    // MARK: - Helpers

    /// Opens the next version on the first language with suggestions.
    func openSuggestions() {
        tab = .next
        guard nextListing != nil else { return }
        let locale = editorLocales.first { suggestionCount(in: $0) > 0 } ?? editorLocale ?? defaultEditorLocale
        if let locale { openEditor(locale) }
    }

    /// The field and language a Store Page suggestion is for.
    func storeField(of suggestion: FieldSuggestion) -> (ListingField, StoreLocale)? {
        guard case let .storePage(code) = suggestion.target.scope, let field = ListingField(rawValue: suggestion.target.field),
              let locale = StoreLocaleCatalog.locale(code: code) else { return nil }
        return (field, locale)
    }

    /// Accepts a batch as one step: the toast's Undo, or Edit → Undo, puts
    /// back exactly what it changed.
    func accept(_ batch: [FieldSuggestion], isForEditing: Bool = false, toast text: String?, offersReview: Bool = true) {
        guard var edited = nextListing, !batch.isEmpty else { return }
        var undo = StorePageSuggestionUndo(drafts: [:], review: suggestions.review)
        if context?.isNextStarted == false { undo.startedFrom = tab }
        tab = .next
        undo.addedLocales = pendingLocales.filter { locale in batch.contains { storeField(of: $0)?.1 == locale } }
        var accepted: [(suggestion: FieldSuggestion, previous: String)] = []
        for suggestion in batch {
            guard let (field, locale) = storeField(of: suggestion), edited.canEdit(field) else { continue }
            let key = ListingFieldKey(locale, field)
            if undo.drafts[key] == nil { undo.drafts[key] = edited.draft(key) }
            let previous = edited.value(field, in: locale)
            edited.update(field, in: locale) { $0.acceptSuggestion(suggestion.value, from: suggestion.source.changeSource) }
            accepted.append((suggestion, previous))
        }
        guard !accepted.isEmpty else { return }
        commit(edited, replacing: Array(undo.drafts.keys))
        for item in accepted {
            suggestions.markAccepted(item.suggestion, previousValue: item.previous, isForEditing: isForEditing)
        }
        suggestionUndo = undo
        addedLanguagesUndo = nil
        if let text { toast = ToastMessage(text: text, canUndo: true, actionTitle: offersReview ? String(localized: "Review & Push") : nil) }
        registerUndo(undo, name: accepted.count == 1 ? String(localized: "Accept Suggestion") : String(localized: "Accept Suggestions"))
    }

    func registerUndo(_ undo: StorePageSuggestionUndo, name: String) {
        guard let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.undoSuggestionBatch(undo) }
        }
        undoManager.setActionName(name)
    }
}
