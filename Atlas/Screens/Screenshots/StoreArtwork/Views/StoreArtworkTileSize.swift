//
//  StoreArtworkTileSize.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// How big a header or search tile is drawn: board 78's at the top of a
/// language's screenshots, or board 94's on Header and Search, with the
/// exact size and what the dashed box says.
enum StoreArtworkTileSize: Hashable {
    case regular
    case large

    func width(_ place: StoreArtworkPlace) -> CGFloat {
        switch (self, place) {
        case (.regular, .header): Metrics.storeArtworkHeaderWidth
        case (.regular, .search): Metrics.storeArtworkSearchWidth
        case (.large, .header): Metrics.headerAndSearchHeaderWidth
        case (.large, .search): Metrics.headerAndSearchSearchWidth
        }
    }

    var height: CGFloat {
        self == .regular ? Metrics.storeArtworkTileHeight : Metrics.headerAndSearchTileHeight
    }

    var fallbackShotWidth: CGFloat {
        self == .regular ? Metrics.storeArtworkFallbackShotWidth : Metrics.headerAndSearchFallbackShotWidth
    }

    /// "21:9 · top of the product page", or large "21:9 · 3840 × 1646 · an
    /// image, or a 5–30 s video".
    func spec(_ place: StoreArtworkPlace) -> String {
        self == .regular ? place.spec : place.largeSpec
    }

    /// "Header", and large "Search results" for the search tile (its spec
    /// line says the rest).
    func title(_ place: StoreArtworkPlace) -> String {
        switch (self, place) {
        case (.large, .search): String(localized: "Search results", comment: "kind:label · Header and Search tile")
        default: place.title
        }
    }

    /// Under "No header": what the App Store does without one, or on Header
    /// and Search what to do about it in this language.
    func emptyHeaderMessage(localeName: String) -> String {
        switch self {
        case .regular:
            String(localized: "The page starts with the icon and name. Apple shows a header only when you add one.", comment: "kind:empty-body")
        case .large:
            String(localized: "Nothing in \(localeName) yet. Add one, or copy one from another language.", comment: "kind:empty-body · Header and Search")
        }
    }
}
