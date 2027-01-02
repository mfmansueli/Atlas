//
//  Metrics+Words.swift
//  Atlas
//

import CoreGraphics

/// README-DS §25 and §36 (boards 111 and 121): Check Words, the same as
/// `design-tokens.json → words`.
extension Metrics {
    /// A keyword as a chip, and between chips.
    static let wordChipHeight: CGFloat = 24
    static let wordChipPadding: CGFloat = 10
    static let wordChipSpacing: CGFloat = 6
    /// Popularity's bar, always with its number.
    static let popularityBarWidth: CGFloat = 34
    static let popularityBarHeight: CGFloat = 4
    static let popularityBarGap: CGFloat = 7
    static let popularityColumnMinWidth: CGFloat = 96
    /// The word's column, against 1 for each of the others.
    static let wordColumnShare: CGFloat = 1.1
    static let wordRowPadding: CGFloat = 8
    static let wordHeaderPadding: CGFloat = 6
    /// The apps beside the table, and the narrowest table that has room for
    /// them: under a 760 pt page they go right below the words.
    static let wordAppsWidth: CGFloat = 284
    static let wordTableMinWidth: CGFloat = 460
    static let wordColumnsSpacing: CGFloat = 16
    static let wordCardSpacing: CGFloat = 14
    /// Between a note's title and its text.
    static let wordNoteSpacing: CGFloat = 2
    static let tryWordWidth: CGFloat = 520
    static let connectAppleAdsWidth: CGFloat = 500
    static let wordCountryWidth: CGFloat = 420
    static let wordCountryListHeight: CGFloat = 260
    /// Make Room…, and a row of a category's most searched words.
    static let makeRoomWidth: CGFloat = 540
    static let categoryRowPadding: CGFloat = 10
    /// From this many characters of the field's 100, its count is in warn.
    static let wordNearLimitCount = 92
}
