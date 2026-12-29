//
//  OverviewWatchLine.swift
//  Atlas
//

import Foundation

/// "Atlas is still checking how the new screenshots did.", while a change
/// on the App Store has no final reading.
enum OverviewWatchLine {
    static func text(_ results: [ResultEntry]) -> String? {
        let open = results.filter { entry in
            guard let reading = entry.reading, entry.change.kind != .prices else { return false }
            return !reading.isFinal
        }
        guard let newest = open.first else { return nil }
        guard open.count == 1 else {
            return String(
                localized: "Atlas is checking how your last \(open.count) changes did.", comment: "kind:status · Overview, changes that are being measured"
            )
        }
        return String(
            localized: "Atlas is still checking how \(ResultWords.changeName(newest.change.kind)) did.",
            comment: "kind:status · Overview, a change that’s being measured; e.g. “the new screenshots”"
        )
    }
}
