//
//  WordsCountries.swift
//  Atlas
//

import Foundation

/// The countries a language's words can be checked in: the ones where
/// people see that page, from Apple's table of languages by country. The
/// words of a page nobody there sees would say nothing.
struct WordsCountries: Hashable, Sendable {
    let locale: StoreLocale
    /// The languages the next version has a page in.
    let pages: Set<String>
    let primary: StoreLocale
    let appName: String

    /// The language's own country: the United States for English (U.S.).
    var first: String { locale.regionCode.uppercased() }

    /// By name.
    var all: [String] {
        let shown = StoreLanguageTable.territories(showing: locale.code, pages: pages, primary: primary.code)
        return Set(shown + [first]).sorted { Self.name(of: $0).localizedStandardCompare(Self.name(of: $1)) == .orderedAscending }
    }

    /// The ones whose name or code has `text`.
    func matching(_ text: String) -> [String] {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return all }
        return all.filter { Self.name(of: $0).localizedStandardContains(text) || $0.caseInsensitiveCompare(text) == .orderedSame }
    }

    static func name(of country: String) -> String {
        Locale.current.localizedString(forRegionCode: country) ?? country
    }

    /// Why people in `country` see this page when it isn't in their own
    /// language; nil when it is.
    func note(for country: String) -> String? {
        guard let own = StoreLanguageTable.defaultCode(in: country), own != locale.code else { return nil }
        if !pages.contains(own), locale == primary {
            return String(
                localized: "\(appName) has no \(StoreLanguageTable.name(of: own)) page, so people there see this one.",
                comment: "kind:note · Check Words, another country"
            )
        }
        guard StoreLanguageTable.codes(in: country).contains(locale.code) else { return nil }
        return String(localized: "People there see this page when they use \(locale.name).", comment: "kind:note · Check Words, another country")
    }
}
