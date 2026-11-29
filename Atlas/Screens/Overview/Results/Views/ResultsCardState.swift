//
//  ResultsCardState.swift
//  Atlas
//

import Foundation

/// What the Results card shows (board 98): a grey skeleton while Apple's
/// reports are read, the rows (or “No results yet”), or the last rows
/// with the day they're from when today's numbers didn't come.
enum ResultsCardState: Hashable, Sendable {
    case loading
    case ready([ResultEntry])
    case failed([ResultEntry], shownDay: Date, details: String)
}
