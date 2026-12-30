//
//  StoreCountryName.swift
//  Atlas
//

import Foundation

/// A storefront's country as a sentence names it: "the United States",
/// "Germany".
enum StoreCountryName {
    /// Countries English writes with "the".
    private static let withArticle: Set = ["US", "GB", "NL", "AE", "PH", "DO", "CZ", "BS", "CF", "KM", "MV", "MH", "SB", "VA", "GM"]

    static func phrase(_ regionCode: String, locale: Locale = .current) -> String {
        let code = regionCode.uppercased()
        return phrase(locale.localizedString(forRegionCode: code) ?? code, regionCode: code, locale: locale)
    }

    /// The same with a name of its own, as App Store Connect gives it.
    static func phrase(_ name: String, regionCode: String, locale: Locale = .current) -> String {
        guard locale.language.languageCode == .english, withArticle.contains(regionCode.uppercased()) else { return name }
        return "the " + name
    }
}
