//
//  StoreLanguageTable+Pages.swift
//  Atlas
//

import Foundation

// Which of an app's pages people in a country see. Apple shows the country's
// own language when the app has it, and the app's primary language when it
// doesn't; someone whose device uses another language the country offers
// sees that page instead.
extension StoreLanguageTable {
    /// Whether people in `territory` can see the page in `code` of an app
    /// with `pages` and `primary` as its primary language.
    static func shows(_ code: String, in territory: String, pages: Set<String>, primary: String) -> Bool {
        guard let first = defaultCode(in: territory), pages.contains(code) else { return false }
        if codes(in: territory).contains(code) { return true }
        return code == primary && !pages.contains(first)
    }

    /// The countries where people can see the page in `code`, by code.
    static func territories(showing code: String, pages: Set<String>, primary: String) -> [String] {
        byTerritory.keys.filter { shows(code, in: $0, pages: pages, primary: primary) }.sorted()
    }
}
