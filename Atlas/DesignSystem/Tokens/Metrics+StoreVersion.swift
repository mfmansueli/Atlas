//
//  Metrics+StoreVersion.swift
//  Atlas
//

import CoreGraphics

/// README-DS §20 (board 106): the two version tabs, the bar under them and
/// the Store Page's texts and preview, the same as
/// `design-tokens.json → storeVersion`.
extension Metrics {
    /// "On the App Store | Next Version": the track, and a tab in it.
    static let versionTabsRadius: CGFloat = 14
    static let versionTabsPadding: CGFloat = 3
    static let versionTabRadius: CGFloat = 11
    static let versionTabMinWidth: CGFloat = 190
    static let versionTabHeight: CGFloat = 46
    static let versionTabIcon: CGFloat = 16
    static let versionTabIconGap: CGFloat = 10
    /// The bar without a language picker is never lower than this.
    static let versionBarMinHeight: CGFloat = 50
    /// The buttons go on the next line rather than leave a longer text
    /// narrower than this.
    static let versionBarTextMinWidth: CGFloat = 240
    static let versionBarTextSpacing: CGFloat = 1
    static let versionBarTrailing: CGFloat = 10
    /// The line round the bar and the chosen tab, and with Increase
    /// Contrast.
    static let versionEdge: CGFloat = 0.5
    static let versionEdgeContrast: CGFloat = 1
    /// The row over the bar without its tabs is never lower than this.
    static let storePageHeaderMinHeight: CGFloat = 32
    /// Between the tabs, the bar and the texts.
    static let storePageBlockSpacing: CGFloat = 10
    /// A text to read: above and below it, and from its label.
    static let readTextPadding: CGFloat = 13
    static let readTextSpacing: CGFloat = 5
    static let readTextSkeletonHeight: CGFloat = 58
    /// The App Store page beside the texts, and the narrowest page that has
    /// room for it.
    static let storePreviewWidth: CGFloat = 290
    static let storePreviewMinPageWidth: CGFloat = 900
    /// The line under a text of the preview that's suggested or changed.
    static let storePreviewUnderline: CGFloat = 1.5
}
