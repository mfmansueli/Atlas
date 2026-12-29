//
//  NextUpSnapshot.swift
//  Atlas
//

import Foundation

/// What an app's list holds now, in order.
struct NextUpSnapshot: Hashable, Sendable {
    var appName: String
    /// Ranked: by impact, newest first inside each.
    var entries: [NextUpEntry]

    var count: Int { entries.count }
    var isEmpty: Bool { entries.isEmpty }

    /// The first `limit` items, for the menu bar.
    func prefix(_ limit: Int) -> [NextUpEntry] {
        Array(entries.prefix(limit))
    }
}
