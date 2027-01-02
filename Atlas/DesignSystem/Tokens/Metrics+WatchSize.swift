//
//  Metrics+WatchSize.swift
//  Atlas
//

import CoreGraphics

/// README-DS §33: changing the Apple Watch size, the same as
/// `design-tokens.json → watchSize`.
extension Metrics {
    static let watchSizeSheetWidth: CGFloat = 560
    static let watchSizeSheetMinHeight: CGFloat = 300
    /// Its most: the sheet is lower in a low window, where the sizes scroll.
    static let watchSizeSheetHeight: CGFloat = 544
    /// The screenshot beside each side of a size change in Review & Push.
    static let watchSwapThumbWidth: CGFloat = 34
    /// What comes off is dimmed.
    static let watchComesOffOpacity: Double = 0.45
}
