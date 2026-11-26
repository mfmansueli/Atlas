//
//  Metrics+HeaderAndSearch.swift
//  Atlas
//

import CoreGraphics

/// Header and Search (board 94): the open language's header and search
/// results artwork, large; "In every language"; the copy sheet.
extension Metrics {
    /// The large header (21:9) and search (3:2) tiles: the same height,
    /// side by side when the page is wide enough.
    static let headerAndSearchTileHeight: CGFloat = 201
    static let headerAndSearchHeaderWidth: CGFloat = 470
    static let headerAndSearchSearchWidth: CGFloat = 302
    /// A screenshot in the large search tile when there's no search artwork.
    static let headerAndSearchFallbackShotWidth: CGFloat = 80
    /// "In every language": the language column's narrowest, and Open's.
    static let headerAndSearchLanguageMinWidth: CGFloat = 120
    static let headerAndSearchOpenColumnWidth: CGFloat = 88
    /// "Use the … Artwork in Other Languages".
    static let artworkCopySheetWidth: CGFloat = 480
    /// Its list of languages scrolls past this.
    static let artworkCopyListMaxHeight: CGFloat = 260
}
