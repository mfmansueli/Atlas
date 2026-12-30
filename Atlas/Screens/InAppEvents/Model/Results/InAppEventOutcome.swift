//
//  InAppEventOutcome.swift
//  Atlas
//

import Foundation

/// What Atlas can say about how an ended event did: its numbers, or why
/// there are none.
enum InAppEventOutcome: Hashable, Sendable {
    case counted(InAppEventResults)
    case gap(InAppEventResultsGap)

    var results: InAppEventResults? {
        if case let .counted(results) = self { return results }
        return nil
    }

    var gap: InAppEventResultsGap? {
        if case let .gap(gap) = self { return gap }
        return nil
    }
}
