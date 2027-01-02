//
//  Metrics+DeviceCaptures.swift
//  Atlas
//

import CoreGraphics

/// Importing captures for Apple Watch and Apple Vision Pro (board 117,
/// README-DS §32): the page's picture of what happens to a capture, the
/// Import sheet, Choose one size and the screenshots Atlas made.
/// design-tokens.json `screenshots.captures`.
extension Metrics {
    static let captureImportSheetWidth: CGFloat = 640
    static let captureSizeSheetWidth: CGFloat = 560
    static let captureCaptionSheetWidth: CGFloat = 480
    /// The list scrolls past this, never the sheet.
    static let captureImportListMaxHeight: CGFloat = 360
    /// A file's picture in the sheets.
    static let captureFileWidthWatch: CGFloat = 34
    static let captureFileHeightWatch: CGFloat = 41
    static let captureFileWidthVision: CGFloat = 64
    static let captureFileHeightVision: CGFloat = 36
    /// The page's picture: your capture, and what Atlas makes of it.
    static let captureFlowWidthWatch: CGFloat = 100
    static let captureFlowHeightWatch: CGFloat = 122
    static let captureFlowRadiusWatch: CGFloat = 20
    static let captureFlowWidthVision: CGFloat = 204
    static let captureFlowHeightVision: CGFloat = 115
    static let captureFlowTextMaxWidth: CGFloat = 210
    static let captureFlowGap: CGFloat = 18
    /// The empty card's sentence, and its space above and below.
    static let captureEmptyTextMaxWidth: CGFloat = 460
    static let captureEmptyTopPadding: CGFloat = 30
    static let captureEmptyBottomPadding: CGFloat = 26
    /// A screenshot Atlas made, beside its caption.
    static let captureResultWidth: CGFloat = 128
    static let captureResultHeight: CGFloat = 72
}
