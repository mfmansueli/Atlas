//
//  LoopRunUnit.swift
//  Atlas
//

import Foundation

/// One countable unit of an assistant's run, as a grow plan's and Change
/// the App…'s step lists show it (boards 99, 100): done (ok check), now
/// (the ai spark) or later (label3).
struct LoopRunUnit: Identifiable, Hashable, Sendable {
    enum State: Hashable, Sendable {
        case done
        case now
        case later
        /// The step that failed: amber, never purple.
        case failed
    }

    var id: Int
    var title: String
    var state: State
}
