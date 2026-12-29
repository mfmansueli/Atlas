//
//  Metrics+Loop.swift
//  Atlas
//

import CoreGraphics

/// README-DS §18 (boards 95–102): the Loop's sizes, the same as
/// `design-tokens.json → loop`.
extension Metrics {
    /// The column a Loop row's leading symbol sits in.
    static let loopLeadSize: CGFloat = 22
    /// The shortest a Loop row is.
    static let loopRowMinHeight: CGFloat = 52
    /// Anything greyed out in a Loop list.
    static let loopDimmedOpacity: Double = 0.6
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
