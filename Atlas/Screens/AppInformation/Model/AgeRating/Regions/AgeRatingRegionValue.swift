//
//  AgeRatingRegionValue.swift
//  Atlas
//

import Foundation

/// A country's age rating: as Apple writes it, and the API's value, which
/// is how Atlas's calculation and Apple's own value are compared.
struct AgeRatingRegionValue: Hashable, Sendable {
    let title: String
    let apiValue: String

    init(title: String, apiValue: String) {
        self.title = title
        self.apiValue = apiValue
    }

    init(_ row: AgeRatingTable.Row) {
        self.init(title: row.title, apiValue: row.apiValue)
    }

    init(_ rating: AgeRating) {
        self.init(title: rating.title, apiValue: rating.apiValue)
    }
}
