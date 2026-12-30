//
//  Metrics+ReviewSheet.swift
//  Atlas
//

import CoreGraphics

/// README-DS §15: Review & Push's sheet, the same as `design-tokens.json →
/// reviewSheet`.
extension Metrics {
    static let reviewSheetWidth: CGFloat = 800
    /// In a tall window; in a lower one the sheet gets shorter and its list
    /// scrolls.
    static let reviewSheetHeight: CGFloat = 660
    /// With images: room for old → new side by side.
    static let reviewSheetImagesWidth: CGFloat = 860
    static let reviewSheetImagesHeight: CGFloat = 690
    /// The window shows above the sheet, as with Submit's: at 860 × 560 the
    /// sheet ends where the window does.
    static let reviewSheetWindowMargin: CGFloat = 52
    /// The title and the footer's sentence are never narrower than this:
    /// the controls beside them give way first.
    static let reviewSheetTextMinWidth: CGFloat = 200
    /// Restore Previous Screenshots…, over it and never taller.
    static let reviewRestoreSheetWidth: CGFloat = 760
    static let reviewRestoreSheetHeight: CGFloat = 540
}
