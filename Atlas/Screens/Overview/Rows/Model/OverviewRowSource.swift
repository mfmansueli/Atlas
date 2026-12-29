//
//  OverviewRowSource.swift
//  Atlas
//

import Foundation

/// Who brought a row, and how sure they are.
struct OverviewRowSource: Hashable, Sendable {
    /// An assistant's name; nil when Atlas found it by itself.
    var assistant: String?
    var howSure: HowSure?

    static let atlas = OverviewRowSource()

    /// "Suggested by Claude Code · Fairly sure", "Found by Atlas".
    var text: String {
        let who = assistant.map { String(localized: "Suggested by \($0)", comment: "kind:hint · who brought an Overview row") }
            ?? String(localized: "Found by Atlas", comment: "kind:hint · who brought an Overview row")
        // What Atlas read itself isn't a guess unless it says so.
        guard let howSure, assistant != nil || howSure != .sure else { return who }
        return "\(who) · \(howSure.word)"
    }
}
