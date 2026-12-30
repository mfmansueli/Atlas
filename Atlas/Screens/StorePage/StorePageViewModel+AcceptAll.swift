//
//  StorePageViewModel+AcceptAll.swift
//  Atlas
//

import Foundation

// The language bar and the App Store preview: how many suggestions wait in
// each language, Accept n in this language, and Accept All Languages, which
// shows them first unless the person said not to.
extension StorePageViewModel {
    // MARK: - Reading

    /// The language picker and the buttons for its suggestions, once a
    /// language is open. Suggestions are for the next version, so a version
    /// to read counts none.
    func languageBarModel(acceptsRightAway: Bool) -> LanguageBarModel? {
        guard let current = editorLocale else { return nil }
        let isReading = isReading
        let entries = editorLocales.map { locale in
            LanguageBarEntry(
                locale: locale,
                count: isReading ? 0 : visibleSuggestions(in: locale).count,
                comingCount: isReading ? 0 : comingCount(in: locale),
                isNewPage: isNewLanguage(locale)
            )
        }
        var model = LanguageBarModel(entries: entries, current: current, acceptsRightAway: acceptsRightAway, countsSuggestions: !isReading)
        model.statusText = languageStatus(current)
        return model
    }

    /// What Accept All Languages offers, the open language first in focus.
    func acceptAllSelection() -> AcceptAllSelection {
        let groups = editorLocales.compactMap { locale -> AcceptAllGroup? in
            let items = visibleSuggestions(in: locale).compactMap { suggestion -> AcceptAllItem? in
                guard let (field, _) = storeField(of: suggestion) else { return nil }
                return AcceptAllItem(
                    id: suggestion.id,
                    title: field.title,
                    source: suggestion.source,
                    current: nextValue(field, in: locale),
                    suggested: suggestion.value,
                    reason: suggestion.reason
                )
                .reading(suggestion.layers, lines: suggestion.translationLines())
            }
            guard !items.isEmpty else { return nil }
            return AcceptAllGroup(
                id: locale.code,
                title: locale.name,
                regionCode: locale.regionCode,
                isNewPage: isNewLanguage(locale),
                isRightToLeft: locale.isRTL,
                items: items
            )
        }
        return AcceptAllSelection(kind: .storePage, groups: groups, focus: editorLocale?.code)
    }

    /// The shown version's page in `locale`: what's in the fields, or with
    /// Suggested, the next version's with the suggestions on top.
    func previewModel(in locale: StoreLocale, showsSuggested: Bool) -> AppStorePreviewModel {
        func text(_ field: ListingField) -> AppStorePreviewText {
            if showsSuggested, tab == .next, let suggestion = shownSuggestion(field, in: locale) {
                return AppStorePreviewText(value: suggestion.value, isSuggested: true)
            }
            // The one text that changes on the App Store tab is marked, so
            // it's easy to find on the page people see now.
            return AppStorePreviewText(value: value(field, in: locale), isChanged: tab == .live && draft(field, in: locale).isPending)
        }
        // The App Store has no What's New for an app's first version.
        let hasWhatsNew = content?.version.listingVersion.isFirstVersion != true
        return AppStorePreviewModel(
            locale: locale,
            name: text(.name),
            subtitle: text(.subtitle),
            promotionalText: text(.promotionalText),
            description: text(.description),
            whatsNew: hasWhatsNew ? text(.whatsNew) : AppStorePreviewText(),
            whatsNewNote: hasWhatsNew
                ? nil : String(localized: "Not shown for a first version", comment: "kind:status · App Store preview, What’s New of an app’s first version"),
            versionString: content?.version.versionString ?? ""
        )
    }

    // MARK: - Accepting

    /// The language bar's button: right away when the person said not to
    /// ask, otherwise the sheet.
    func acceptAllLanguages(withoutAsking: Bool) {
        guard withoutAsking else {
            sheet = .acceptAll
            return
        }
        // What sounds off to a native speaker waits for the person (board 77).
        let all = editorLocales.flatMap { visibleSuggestions(in: $0) }
        let batch = all.filter { !$0.soundsOff() }
        var text = AcceptAllKind.storePage.acceptedText(batch.count, groups: languageCount(of: batch), withoutAsking: true)
        if batch.count < all.count { text += " " + AcceptAllKind.storePage.soundsOffLeftText(all.count - batch.count) }
        accept(batch, toast: text)
    }

    /// The sheet's Accept: only what was left ticked.
    func acceptSuggestions(ids: Set<String>, turnedOffAsking: Bool) {
        let batch = editorLocales.flatMap { visibleSuggestions(in: $0) }.filter { ids.contains($0.id) }
        accept(batch, toast: AcceptAllKind.storePage.acceptedText(batch.count, groups: languageCount(of: batch), turnedOffAsking: turnedOffAsking))
    }

    private func languageCount(of batch: [FieldSuggestion]) -> Int {
        Set(batch.compactMap { storeField(of: $0)?.1 }).count
    }
}
