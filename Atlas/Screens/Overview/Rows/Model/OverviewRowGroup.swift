//
//  OverviewRowGroup.swift
//  Atlas
//

import Foundation

/// Rows under one title in the version card: "Apple needs this", "Apple
/// may reject 1.2.2 for this".
struct OverviewRowGroup: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var rows: [OverviewRowContent]
    /// Rows before "Show N More"; nil shows them all.
    var shownCount: Int?
}
