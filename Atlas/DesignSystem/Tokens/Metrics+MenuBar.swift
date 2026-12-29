//
//  Metrics+MenuBar.swift
//  Atlas
//

import CoreGraphics

/// README-DS §18.3 (board 103): the menu under the menu bar icon, the same
/// as `design-tokens.json → menuBar`.
extension Metrics {
    static let menuBarWidth: CGFloat = 330
    /// From a row's edge to its symbol, its count and the separators' ends.
    static let menuBarRowInset: CGFloat = 10
    static let menuBarRowSpacing: CGFloat = 1
    static let menuBarRowMinHeight: CGFloat = 28
    /// The fade, and the chevron on it, where the list goes on above or below.
    static let menuBarListFade: CGFloat = 14
}
