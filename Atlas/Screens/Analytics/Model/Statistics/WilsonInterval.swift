//
//  WilsonInterval.swift
//  Atlas
//

import Foundation

/// The Wilson score interval of a proportion at 90%.
struct WilsonInterval: Hashable, Sendable {
    var low: Double
    var high: Double
    /// The proportion itself, unclamped: over 1 when there were more than
    /// the total (more downloads than page views).
    var value: Double
    var halfWidth: Double

    static let zero = WilsonInterval(low: 0, high: 0, value: 0, halfWidth: 0)

    /// More counted than the total it's a share of: not a share at all.
    var isOverTotal: Bool { value > 1 }
}
