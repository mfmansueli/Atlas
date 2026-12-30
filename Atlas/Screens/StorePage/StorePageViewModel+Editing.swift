//
//  StorePageViewModel+Editing.swift
//  Atlas
//

import Foundation

// Editing fields, keywords, machine-translation tags and Fill. Every
// change goes through `StoreListing`, so its rules apply, then
// `commit(_:on:)`. Fields are the shown tab's; Fill writes to the next
// version and shows it.
extension StorePageViewModel {
    /// You typed in a field. Ignored when the field is read-only.
    func edit(_ field: ListingField, in locale: StoreLocale, to value: String) {
        guard var listing, canEdit(field, in: locale), listing.value(field, in: locale) != value else { return }
        listing.edit(field, in: locale, to: value)
        commit(listing, on: tab)
    }

    /// "Mark Reviewed" on one field: the text stays, the tag goes. A text
    /// both versions have is reviewed in both.
    func markReviewed(_ field: ListingField, in locale: StoreLocale) {
        let text = value(field, in: locale)
        for tab in StoreVersionTab.allCases {
            guard var listing = (tab == .live ? live : next)?.listing, listing.value(field, in: locale) == text else { continue }
            listing.markReviewed(field, in: locale)
            commit(listing, on: tab)
        }
    }

    /// "Mark All Reviewed" for the editor's locale.
    func markAllReviewed(in locale: StoreLocale) {
        for field in machineTranslatedFields(in: locale) {
            markReviewed(field, in: locale)
        }
    }

    func machineTranslatedFields(in locale: StoreLocale) -> [ListingField] {
        listing?.machineTranslatedFields(in: locale) ?? []
    }

    // MARK: - Keywords

    /// Tokens, length and waste for a locale's keywords, against its own
    /// name and subtitle.
    func keywordAnalysis(in locale: StoreLocale) -> KeywordAnalysis {
        KeywordAnalysis(keywords: value(.keywords, in: locale), name: value(.name, in: locale), subtitle: value(.subtitle, in: locale))
    }

    /// A token's "×".
    func removeKeyword(at index: Int, in locale: StoreLocale) {
        edit(.keywords, in: locale, to: keywordAnalysis(in: locale).removingToken(at: index))
    }

    /// "Optimize · saves n characters": drops duplicates, words already in the
    /// name or subtitle, and spaces after commas.
    func optimizeKeywords(in locale: StoreLocale) {
        edit(.keywords, in: locale, to: keywordAnalysis(in: locale).optimized)
    }

    // MARK: - Fill

    /// "Copy from a sibling locale" items that have something to copy.
    var siblingPairs: [LocaleSiblingPair] {
        guard let listing = nextListing else { return [] }
        return StoreLocaleCatalog.siblingPairs.filter { pair in
            listing.contains(pair.source) && listing.fields.contains { field in
                listing.canEdit(field) && !listing.value(field, in: pair.source).isEmpty && listing.value(field, in: pair.target).isEmpty
            }
        }
    }

    /// Copies what the target is missing from its sibling, as your edits.
    func copy(_ pair: LocaleSiblingPair) {
        guard var listing = nextListing else { return }
        tab = .next
        let copied = listing.copy(pair)
        commit(listing)
        notice = copied.count == 1
            ? String(localized: "Copied 1 field from \(pair.source.name) to \(pair.target.name).")
            : String(localized: "Copied \(copied.count) fields from \(pair.source.name) to \(pair.target.name).")
    }

    /// "Copy URLs from English": the URLs `locale` is missing, from the
    /// primary locale.
    func copyURLs(to locale: StoreLocale) {
        guard var listing = nextListing else { return }
        tab = .next
        listing.copyURLs(to: locale)
        commit(listing)
    }

    /// Copies the primary locale's URLs into every locale missing them.
    func copyURLsToEveryLocale() {
        guard var listing = nextListing else { return }
        tab = .next
        var count = 0
        for locale in listing.locales where locale != listing.primaryLocale {
            count += listing.copyURLs(to: locale).count
        }
        commit(listing)
        notice = count == 1 ? String(localized: "Copied 1 URL.") : String(localized: "Copied \(count) URLs.")
    }

    /// Locales missing a URL the primary locale has.
    var hasURLsToCopy: Bool {
        guard let listing = nextListing else { return false }
        return listing.locales.contains { locale in
            locale != listing.primaryLocale && listing.fields.contains { field in
                field.isURL && listing.canEdit(field) && listing.value(field, in: locale).isEmpty
                    && !listing.value(field, in: listing.primaryLocale).isEmpty
            }
        }
    }

    /// App Store locales "Add Locale" offers, by name.
    var addableLocales: [StoreLocale] {
        (nextListing?.addableLocales ?? []).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    // MARK: - Editor navigation

    /// The editor's locale picker, the same on both tabs: the next version's
    /// locales, primary first, then the new ones (`newEditorLocales`).
    var editorLocales: [StoreLocale] { appStoreEditorLocales + newEditorLocales }

    /// The picker's first part: the locales the App Store page has.
    var appStoreEditorLocales: [StoreLocale] {
        (nextListing?.displayLocales ?? []).filter { !isNewLanguage($0) }
    }

    /// The previous or next locale in the picker (‹ ›).
    func stepEditorLocale(by offset: Int) {
        let locales = editorLocales
        guard let current = editorLocale, let index = locales.firstIndex(of: current), !locales.isEmpty else { return }
        editorLocale = locales[(index + offset + locales.count) % locales.count]
        editorFocus = nil
    }

    /// The editor's locale has no text at all: "Korean has no text yet".
    func isEmptyLocale(_ locale: StoreLocale) -> Bool {
        listing?.localeListing(locale)?.isEmpty ?? true
    }
}
