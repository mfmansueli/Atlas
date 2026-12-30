//
//  Metrics+AppTags.swift
//  Atlas
//

import CoreGraphics

/// README-DS §22 (board 108): App Tags' rows and the preview beside them,
/// the same as `design-tokens.json → appTags`.
extension Metrics {
    static let appTagRowMinHeight: CGFloat = 48
    static let appTagRowPadding: CGFloat = 10
    /// Between the name, its state and the switch.
    static let appTagRowGap: CGFloat = 11
    /// The app as the App Store shows it, and the narrowest page that has
    /// room for it.
    static let appTagsPreviewWidth: CGFloat = 284
    static let appTagsPreviewMinPageWidth: CGFloat = 760
    static let appTagsPreviewPadding: CGFloat = 14
    static let appTagsPreviewGap: CGFloat = 11
    static let appTagsPreviewIcon: CGFloat = 44
    static let appTagsPreviewButton: CGFloat = 24
    static let appTagChipHeight: CGFloat = 20
    static let appTagChipSpacing: CGFloat = 5
    /// What the list keeps while the preview shows.
    static let appTagsListMinWidth = appTagsPreviewMinPageWidth - 2 * Spacing.xLarge - Spacing.large - appTagsPreviewWidth
}
