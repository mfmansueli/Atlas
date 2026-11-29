//
//  NextUpImpact.swift
//  Atlas
//

import Foundation

/// How much an item of Next up matters (README-DS §10, board 97), which
/// orders the list: what stops App Review, then money, then who sees the
/// page, then the rest.
enum NextUpImpact: Int, CaseIterable, Comparable, Hashable, Sendable {
    case blocksAppReview
    case revenue
    case reach
    case polish

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// The group's title in the list.
    var title: String {
        switch self {
        case .blocksAppReview: String(localized: "Blocks App Review", comment: "kind:group-title · Next up")
        case .revenue: String(localized: "Revenue", comment: "kind:group-title · Next up")
        case .reach: String(localized: "Reach", comment: "kind:group-title · Next up")
        case .polish: String(localized: "Polish", comment: "kind:group-title · Next up")
        }
    }
}
