//
//  NextUpBuilder.swift
//  Atlas
//

import Foundation

/// Ranks what the sources found into Next up (board 97): one list by
/// impact (Blocks App Review → Revenue → Reach → Polish), the newest first
/// inside each level; an id two sources share is kept once.
enum NextUpBuilder {
    static func build(_ sources: [any NextUpSource], context: NextUpContext) -> NextUpSnapshot {
        var seen: Set<String> = []
        let entries = sources.flatMap { $0.entries(in: context) }.filter { seen.insert($0.id).inserted }
        return NextUpSnapshot(appName: context.appName, entries: ranked(entries))
    }

    /// By impact, then what only has to be sent, then newest first, then
    /// by id so the order never jumps.
    static func ranked(_ entries: [NextUpEntry]) -> [NextUpEntry] {
        entries.sorted { lhs, rhs in
            if lhs.impact != rhs.impact { return lhs.impact < rhs.impact }
            if lhs.isMade != rhs.isMade { return lhs.isMade }
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            return lhs.id < rhs.id
        }
    }
}
