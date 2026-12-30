//
//  StoreLanguageTable.swift
//  Atlas
//

import Foundation

/// The languages each country's App Store shows pages in, from Apple's
/// table: the default one, then the ones people can switch to. A page in
/// any other language can't be read there, whatever people speak.
/// https://developer.apple.com/help/app-store-connect/reference/app-information/app-store-localizations
///
/// Apple's page says the language someone sees also depends on their
/// device, the languages the app has and its primary language, so this
/// says what a country *can* show, never what everyone there saw.
enum StoreLanguageTable {
    /// When `rows` was read. Checked again before each release.
    static let readOn = "2026-12-29"

    /// Codes as the App Store Connect API writes them, the default first;
    /// empty for a country Apple's table doesn't have.
    static func codes(in territory: String) -> [String] {
        byTerritory[territory.uppercased()] ?? []
    }

    /// The language of the App Store there when none of the others applies.
    static func defaultCode(in territory: String) -> String? {
        codes(in: territory).first
    }

    /// Whether a page in `code`'s language can be shown there: English
    /// (U.S.) counts for English (U.K.), as both are English.
    static func offers(_ code: String, in territory: String) -> Bool {
        let language = language(of: code)
        return codes(in: territory).contains { self.language(of: $0) == language }
    }

    /// "en" for en-GB; "zh-Hans" stays apart from "zh-Hant", which people
    /// don't read for each other.
    static func language(of code: String) -> String {
        code.hasPrefix("zh-") ? code : String(code.prefix { $0 != "-" })
    }

    /// The offered language most people there use: the system's likely
    /// language for the country, when Apple's table has it.
    static func mainCode(in territory: String) -> String? {
        mainByTerritory[territory.uppercased()]
    }

    /// Worked out once: the system's language data is slow to ask for every
    /// country on every drawing.
    private static let mainByTerritory: [String: String] = Dictionary(
        uniqueKeysWithValues: byTerritory.compactMap { territory, codes in
            guard let likely = likelyLanguage(in: territory), let code = codes.first(where: { language(of: $0) == likely }) else { return nil }
            return (territory, code)
        }
    )

    /// "Hindi", also for a language Atlas's own list doesn't have yet.
    static func name(of code: String) -> String {
        StoreLocaleCatalog.locale(code: code)?.name ?? Locale(identifier: "en").localizedString(forLanguageCode: language(of: code)) ?? code
    }

    /// "hi" for India, "zh-Hant" for Taiwan, "no" for Norway.
    static func likelyLanguage(in territory: String) -> String? {
        let likely = Locale.Language(identifier: Locale.Language(identifier: "und-" + territory.uppercased()).maximalIdentifier)
        guard let code = likely.languageCode?.identifier else { return nil }
        switch code {
        case "zh": return likely.script?.identifier == "Hant" ? "zh-Hant" : "zh-Hans"
        // App Store Connect's own codes.
        case "nb", "nn": return "no"
        case "iw": return "he"
        default: return code
        }
    }

    /// Every row, by country.
    static let byTerritory: [String: [String]] = Dictionary(
        rows.split(separator: "\n").compactMap { row -> (String, [String])? in
            let parts = row.split(separator: " ").map(String.init)
            return parts.first.map { ($0, Array(parts.dropFirst())) }
        },
        uniquingKeysWith: { first, _ in first }
    )
}
