//
//  Metrics+AppleWait.swift
//  Atlas
//

import CoreGraphics

/// README-DS §35 (board 120): a section waiting for Apple, the same as
/// `design-tokens.json → appleWait`.
extension Metrics {
    /// The clock before the sentence.
    static let appleWaitSymbol: CGFloat = 14
    /// Why Atlas is waiting, and its rows' round symbols.
    static let appleWaitSheetWidth: CGFloat = 480
    static let appleWaitLeadSize: CGFloat = 22
    static let appleWaitLeadSymbol: CGFloat = 12
}
