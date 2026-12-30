//
//  Metrics+Submit.swift
//  Atlas
//

import CoreGraphics

/// README-DS §21 (board 107): the Submit sheet's sizes, the same as
/// `design-tokens.json → submit`.
extension Metrics {
    /// The list, and what's inside a review.
    static let submitSheetWidth: CGFloat = 620
    /// Build and When Apple approves it.
    static let submitChoiceWidth: CGFloat = 520
    /// Take It Out's question.
    static let submitTakeOutWidth: CGFloat = 440
    /// A row is never lower than this.
    static let submitRowHeight: CGFloat = 48
    static let submitCheckboxSize: CGFloat = 16
    /// A row's round symbol, where it has no checkbox.
    static let submitLeadSize: CGFloat = 22
    static let submitLeadSymbol: CGFloat = 12
    /// The window shows around the sheet: at 860 × 560 the sheet fills the
    /// content, and only the list scrolls.
    static let submitSheetWindowMargin: CGFloat = 52
    /// What's New written in the sheet.
    static let submitTextHeight: CGFloat = 120
}
