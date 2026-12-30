//
//  StorePageViewModel+Reading.swift
//  Atlas
//

import Foundation

// What the views read: the shown tab's texts and what can change in them,
// and the next version's, which suggestions, translations and the tools
// write to from either tab.
extension StorePageViewModel {
    // MARK: - The shown tab

    var shown: StorePageEdition? { tab == .live ? live : next }

    /// The shown version's texts and IDs as App Store Connect has them.
    var content: StorePageContent? { shown?.content }

    /// The shown version's texts with pending changes and tags on top: what
    /// the grid and the editor show.
    var listing: StoreListing? { shown?.listing }

    /// The next version's texts can change: it isn't with Apple.
    var isVersionEditable: Bool { context?.canEditTexts ?? false }

    var coverage: ListingCoverageGrid? { listing?.coverage }

    /// "10 of 50 locales · 11 missing · 1 over the limit · …".
    var summaryLine: String { coverage?.summary.line ?? "" }

    func value(_ field: ListingField, in locale: StoreLocale) -> String {
        listing?.value(field, in: locale) ?? ""
    }

    func draft(_ field: ListingField, in locale: StoreLocale) -> ListingFieldDraft {
        listing?.draft(field, in: locale) ?? ListingFieldDraft()
    }

    func canEdit(_ field: ListingField) -> Bool {
        listing?.canEdit(field) ?? false
    }

    /// Whether the field can change in `locale` on the shown tab: a language
    /// the live version doesn't have can't be written there, since App Store
    /// Connect makes new ones only in the next version.
    func canEdit(_ field: ListingField, in locale: StoreLocale) -> Bool {
        canEdit(field) && (tab == .next || isOnAppStore(locale))
    }

    /// Over the limit, an invalid URL, empty or fine.
    func validation(of field: ListingField, in locale: StoreLocale) -> ListingFieldValidation {
        listing?.validation(of: field, in: locale) ?? .empty
    }

    /// What App Review would reject in the field's text: a warning, not a
    /// block, since the person may know better (an approved Android
    /// companion, an app in the Kids Category).
    func guidelineIssues(_ field: ListingField, in locale: StoreLocale) -> [StoreTextGuidelineIssue] {
        StoreTextGuidelineCheck.issues(in: value(field, in: locale), for: field)
    }

    // MARK: - The next version

    var nextContent: StorePageContent? { next?.content }

    var nextListing: StoreListing? { next?.listing }

    func nextValue(_ field: ListingField, in locale: StoreLocale) -> String {
        nextListing?.value(field, in: locale) ?? ""
    }

    // MARK: - Languages

    /// The first language the editor shows: the page's primary one.
    var defaultEditorLocale: StoreLocale? { (nextListing ?? listing)?.primaryLocale }

    /// People see `locale`'s page on the App Store now.
    func isOnAppStore(_ locale: StoreLocale) -> Bool {
        live?.content.ids.versionLocalizations[locale] != nil
    }

    /// The language of the page people using `locale` see on the App Store:
    /// their own, or the primary one's when it isn't there. Nil before the
    /// first version is out.
    func languagePeopleSee(for locale: StoreLocale) -> StoreLocale? {
        guard let live else { return nil }
        return isOnAppStore(locale) ? locale : live.listing.primaryLocale
    }

    /// The localizations whose screenshots the App Store preview draws: the
    /// shown version's, or the live one's while App Store Connect doesn't
    /// have the next.
    var previewLocalizations: [StoreLocale: String] {
        let edition = shown?.queued == nil ? shown : live
        return edition?.content.ids.versionLocalizations ?? [:]
    }

    /// Opens the editor on a locale, scrolled to `field`.
    func openEditor(_ locale: StoreLocale, field: ListingField? = nil) {
        editorLocale = locale
        editorFocus = field
        mode = .editor
    }
}
