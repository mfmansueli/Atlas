//
//  Metrics+Promoted.swift
//  Atlas
//

import CoreGraphics

/// README-DS §24 (board 110): Pricing's Promoted page, the same as
/// `design-tokens.json → promoted`.
extension Metrics {
    /// The App Store preview beside the list, and the page's width under
    /// which it hides.
    static let promotedPreviewWidth: CGFloat = 284
    static let promotedPreviewMinPageWidth: CGFloat = 760
    /// A purchase's picture in the list and in the preview.
    static let promotedPictureSize: CGFloat = 44
    static let promotedPictureRadius: CGFloat = 10
    /// The handle a row is dragged by.
    static let promotedHandleWidth: CGFloat = 14
    /// The sheets, and the picture in them.
    static let promotedSheetWidth: CGFloat = 560
    /// What's above a sheet's footer scrolls past this height, so the
    /// sheet fits the smallest window (860 × 560).
    static let promotedSheetBodyMaxHeight: CGFloat = 460
    static let promotedSheetPictureSize: CGFloat = 112
    static let promotedSheetPictureRadius: CGFloat = 22
    /// The purchases to choose from scroll past this height.
    static let promotedChoicesMaxHeight: CGFloat = 220
    /// Choose File… and Make the Picture… are equally wide.
    static let promotedSheetButtonWidth: CGFloat = 150
}
