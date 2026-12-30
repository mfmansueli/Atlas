//
//  StorePageReadText.swift
//  Atlas
//

import Foundation

/// One text of a version to read (README-DS §20): its name, what helps to
/// understand it, and the whole text.
struct StorePageReadText: Identifiable, Hashable, Sendable {
    let field: ListingField
    /// As the version has it; empty when it isn't filled in.
    let text: String
    /// The version's number, for What's New.
    var versionString: String?
    /// The language it's written in.
    let language: StoreLocale

    var id: ListingField { field }
    var isEmpty: Bool { text.isEmpty }

    /// "in 1.3" beside What's New, and who reads the keywords; nil where the
    /// name is enough.
    var note: String? {
        switch field {
        case .whatsNew:
            versionString.map { String(localized: "in \($0)", comment: "kind:caption · Store Page, beside What’s New; the version’s number") }
        case .keywords:
            String(localized: "Only App Store search reads them", comment: "kind:caption · Store Page, beside Keywords")
        default: nil
        }
    }

    /// Links are written from the left in every language.
    var isRightToLeft: Bool { language.isRTL && !field.isURL }
}
