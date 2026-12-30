//
//  SetupStepMetrics.swift
//  Atlas
//

import CoreGraphics

/// The first-run steps' widths, from boards 102 and 113.
enum SetupStepMetrics {
    /// The found key, what an own key can't do, who writes suggestions.
    static let column: CGFloat = 660
    /// Free's one app (board 102).
    static let choice: CGFloat = 620
    /// Connect's two cards side by side.
    static let cards: CGFloat = 820
}
