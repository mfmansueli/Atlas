//
//  ReviewArtwork.swift
//  Atlas
//

import Foundation

/// A header or a search result's artwork in the App Asset Library that App
/// Review hasn't seen, and where it's placed.
struct ReviewArtwork: Hashable, Sendable {
    enum Place: String, Hashable, Sendable {
        case header = "PRODUCT_PAGE_HEADER_ASSET"
        case search = "APP_STORE_SEARCH_RESULTS_ASSET"
    }

    var id: String
    var isVideo: Bool
    var places: Set<Place>
}
