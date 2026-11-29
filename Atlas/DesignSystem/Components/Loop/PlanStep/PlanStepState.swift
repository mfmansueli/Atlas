//
//  PlanStepState.swift
//  Atlas
//

import Foundation

/// Where a grow plan's step stands (README-DS §18.5, board 99).
enum PlanStepState: CaseIterable, Hashable, Sendable {
    /// From the assistant, waiting for you: a purple numbered lead.
    case suggested
    /// The assistant is writing it: the step's text sweeps (§7 Working).
    case running
    /// Accepted into Next up: neutral, with a check (§7 Accepted).
    case accepted
    /// Dismissed: dimmed, and the action offers Undo (§7 Dismissed).
    case dismissed
    /// Done: an ok check.
    case done

    var leadTone: NextUpLeadTone {
        switch self {
        case .suggested, .running: .ai
        case .accepted, .dismissed: .neutral
        case .done: .ok
        }
    }

    /// Accepted and done show a check instead of the number.
    var showsCheck: Bool { self == .accepted || self == .done }

    var isDimmed: Bool { self == .dismissed }
}
