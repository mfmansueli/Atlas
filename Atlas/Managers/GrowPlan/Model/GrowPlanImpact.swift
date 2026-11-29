//
//  GrowPlanImpact.swift
//  Atlas
//

import Foundation

/// How much a grow plan's step matters, in Next up's order (README-DS
/// §10, §18.3): what blocks App Review, then revenue, reach and polish.
enum GrowPlanImpact: String, CaseIterable, Codable, Hashable, Sendable, Comparable {
    case blocksReview
    case revenue
    case reach
    case polish

    /// 0 first.
    var rank: Int {
        Self.allCases.firstIndex(of: self) ?? Self.allCases.count
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rank < rhs.rank
    }

    /// The codes `propose_plan` takes.
    static var codes: String {
        allCases.map(\.rawValue).formatted(.list(type: .or))
    }
}
