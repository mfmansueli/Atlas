//
//  NextUpImpact.swift
//  Atlas
//

import Foundation

/// What a thing to do moves, the order of every list: App Review first,
/// then revenue, then how many people find the app, then the rest.
enum NextUpImpact: Int, CaseIterable, Comparable, Hashable, Sendable {
    case blocksAppReview
    case revenue
    case reach
    case polish

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
