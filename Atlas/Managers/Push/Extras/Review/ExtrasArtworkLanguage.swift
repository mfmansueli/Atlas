//
//  ExtrasArtworkLanguage.swift
//  Atlas
//

import Foundation

/// One language's header and search changes in Review & Push (board 94),
/// one row each: "Screenshots · German · Header and search: Header added,
/// Search results artwork replaced", with its files under it.
struct ExtrasArtworkLanguage: Hashable, Sendable, Identifiable {
    let locale: String
    let localeName: String
    /// Its header, search and 16:9 items, and deletions, in that order.
    let items: [ExtrasReviewItem]

    var id: String { locale }

    /// "Header added, Search results artwork replaced".
    var changesTitle: String {
        let order = StoreArtworkPlace.allCases
        let changes = items.flatMap(\.placeChanges)
            .enumerated()
            .sorted { lhs, rhs in
                let left = order.firstIndex(of: lhs.element.place) ?? 0
                let right = order.firstIndex(of: rhs.element.place) ?? 0
                return left == right ? lhs.offset < rhs.offset : left < right
            }
            .map(\.element.title)
        var seen: Set<String> = []
        return changes.filter { seen.insert($0).inserted }.joined(separator: ", ")
    }

    /// "Screenshots · German · Header and search: Header added, Search
    /// results artwork replaced".
    var title: String {
        String(
            localized: "Screenshots · \(localeName) · Header and search: \(changesTitle)",
            comment: "kind:label · Review & Push row, one language's header and search changes"
        )
    }

    /// Each language's header and search items, primary language first,
    /// then by name.
    static func languages(of items: [ExtrasReviewItem], primary: String) -> [ExtrasArtworkLanguage] {
        let artwork = items.filter(\.isStoreArtwork)
        var order: [String] = []
        for item in artwork where !order.contains(item.locale) {
            order.append(item.locale)
        }
        let grouped = Dictionary(grouping: artwork, by: \.locale)
        return order
            .compactMap { code -> ExtrasArtworkLanguage? in
                guard let items = grouped[code], let first = items.first else { return nil }
                return ExtrasArtworkLanguage(locale: code, localeName: first.localeName, items: items)
            }
            .sorted { lhs, rhs in
                if lhs.locale == primary { return rhs.locale != primary }
                if rhs.locale == primary { return false }
                return lhs.localeName.localizedStandardCompare(rhs.localeName) == .orderedAscending
            }
    }
}
