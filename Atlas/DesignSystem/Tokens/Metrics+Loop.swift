//
//  Metrics+Loop.swift
//  Atlas
//

import CoreGraphics

/// README-DS §18 (boards 95–102): the Loop's sizes, the same as
/// `design-tokens.json → loop`.
extension Metrics {
    /// A NextUpItem's (and a PlanStep's) round lead, tinted by its state.
    static let loopLeadSize: CGFloat = 22
    /// The symbol inside the lead.
    static let loopLeadSymbol: CGFloat = 13
    /// Items a NextUpList shows before "Show N More" (§10).
    static let nextUpLimit = 6
    /// The shortest a NextUpItem row is.
    static let loopRowMinHeight: CGFloat = 52
    /// A dismissed plan step, or anything greyed out in a Loop list.
    static let loopDimmedOpacity: Double = 0.6
    /// The focus ring around the item the tour's last tip points at.
    static let loopFocusRing: CGFloat = 3
    /// A MetricTile is never narrower than this; as many fit in a row as can.
    static let metricTileMinWidth: CGFloat = 170
    /// FoundFileCard's raised tile, and the symbol on it.
    static let foundFileTile: CGFloat = 34
    static let foundFileSymbol: CGFloat = 17
    /// An app's icon in "Which app is yours to manage on Free?".
    static let freeAppIcon: CGFloat = 30
    /// Change the App…'s sheet (board 100), and its key-value rows' key
    /// column (Why, Change, Project, Branch, Expected).
    static let changeAppSheet: CGFloat = 540
    static let changeAppKey: CGFloat = 72
}
