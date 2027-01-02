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
    /// Restore previous screenshots, over it and never taller (§33).
    static let reviewRestoreSheetWidth: CGFloat = 720
    static let reviewRestoreSheetHeight: CGFloat = 540
    /// With less room than this beside the window's sidebar, the languages
    /// are a strip on top.
    static let reviewRestoreStripWidth: CGFloat = 760
    static let reviewRestoreLanguagesWidth: CGFloat = 210
    static let reviewRestoreThumbWidth: CGFloat = 54
    static let reviewRestoreTabletThumbWidth: CGFloat = 92
}
