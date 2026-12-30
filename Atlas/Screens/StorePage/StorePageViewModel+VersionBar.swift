//
//  StorePageViewModel+VersionBar.swift
//  Atlas
//

import Foundation

// What the version tabs' page says around the texts: the bar's sentence,
// what the language picker says under a language, the texts to read, and
// what the preview shows.
extension StorePageViewModel {
    /// The shown version is there to read: the one on the App Store, or the
    /// next one while Apple has it.
    var isReading: Bool { tab == .live || !isVersionEditable }

    // MARK: - The bar

    /// `languages` is the picker's model; nil in Coverage.
    func barContent(_ context: StoreVersionContext, languages: LanguageBarModel?) -> StorePageBarContent {
        StorePageBarContent(context, tab: tab, facts: StorePageBarContent.Facts(
            language: languages?.current,
            languagePeopleSee: languages.flatMap { languagePeopleSee(for: $0.current) },
            restText: languages?.restText ?? "",
            waiting: waitingSuggestionCount
        ))
    }

    /// Under the language in the picker where there's nothing to review in
    /// it: where its page is. Nil while its suggestions are what matters.
    func languageStatus(_ locale: StoreLocale) -> String? {
        let isMissing = tab == .live ? !isOnAppStore(locale) : isNewLanguage(locale) && suggestionCount(in: locale) == 0
        if isMissing {
            return String(localized: "Not on the App Store yet", comment: "kind:status · language picker, a language without an App Store page")
        }
        if tab == .live {
            return String(localized: "On the App Store", comment: "kind:tab · Store Page, the version people see")
        }
        guard !isVersionEditable else { return nil }
        if SampleStage.isOpen { return SampleText.submittedShort }
        return String(localized: "Sent to Apple", comment: "kind:status · language picker, the version is with Apple")
    }

    // MARK: - Texts to read

    /// The language whose texts and preview show for `locale`: on the App
    /// Store tab, the page people using it see.
    func shownLanguage(for locale: StoreLocale) -> StoreLocale {
        tab == .live ? languagePeopleSee(for: locale) ?? locale : locale
    }

    /// The shown version's texts as App Store Connect has them, in the
    /// editor's order.
    func readTexts(in locale: StoreLocale) -> [StorePageReadText] {
        let language = shownLanguage(for: locale)
        let texts = content?.texts[language] ?? [:]
        return (listing?.fields ?? []).map { field in
            StorePageReadText(field: field, text: texts[field] ?? "", versionString: content?.version.versionString, language: language)
        }
    }

    // MARK: - The preview

    /// "On the App Store", or "Preview" of a version nobody sees yet.
    var previewTitle: String {
        tab == .live
            ? String(localized: "On the App Store", comment: "kind:tab · Store Page, the version people see")
            : String(localized: "Preview", comment: "kind:title · Store Page, over the App Store page beside the texts")
    }

    /// "What people see now", or what they'd see: with the Promotional Text
    /// changed there, after the push.
    func previewSubtitle(in locale: StoreLocale) -> String {
        guard tab == .live else {
            return String(
                localized: "How \(context?.nextNumber ?? "") will look", comment: "kind:description · Store Page, over the preview; the next version’s number"
            )
        }
        return draft(.promotionalText, in: shownLanguage(for: locale)).isPending
            ? String(localized: "After you push", comment: "kind:description · Store Page, over the preview while Promotional Text is changed")
            : String(localized: "What people see now", comment: "kind:description · Store Page, over the preview")
    }

    /// As Is | Suggested: only where this language has suggestions to show.
    func showsSuggestedPreview(in locale: StoreLocale) -> Bool {
        tab == .next && suggestionCount(in: locale) > 0
    }
}
