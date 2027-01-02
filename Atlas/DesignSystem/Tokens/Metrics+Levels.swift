//
//  Metrics+Levels.swift
//  Atlas
//

import CoreGraphics

/// Order of Plans, Pricing's sheet for the levels of a subscription group.
extension Metrics {
    static let levelsSheetWidth: CGFloat = 480
    static let levelsSheetMinHeight: CGFloat = 300
    /// Its most, so it fits the smallest window (860 × 560): more plans
    /// scroll.
    static let levelsSheetMaxHeight: CGFloat = 500
}
