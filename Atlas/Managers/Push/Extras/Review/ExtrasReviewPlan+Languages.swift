//
//  ExtrasReviewPlan+Languages.swift
//  Atlas
//

import Foundation

/// Review & Push lists header and search changes by language (board 94).
extension ExtrasReviewPlan {
    /// Each language with header or search changes waiting.
    var artworkLanguages: [ExtrasArtworkLanguage] {
        ExtrasArtworkLanguage.languages(of: items, primary: primaryLocale)
    }

    /// The header and search items waiting, every language's.
    var artworkItems: [ExtrasReviewItem] { items.filter(\.isStoreArtwork) }

    /// Whether the header and search card shows: artwork was made or given,
    /// or something waits to be deleted.
    var showsArtworkCard: Bool { !artworkKinds.isEmpty || !artworkItems.isEmpty }
}
