//
//  GrowPlanDecision.swift
//  Atlas
//

import Foundation

/// What the person decided about a grow plan's step (board 99).
enum GrowPlanDecision: String, Codable, Hashable, Sendable {
    /// From the assistant, waiting for the person.
    case suggested
    /// In Next up; nothing is sent.
    case accepted
    /// Left out of the plan; Undo brings it back.
    case dismissed
    /// Done: what it asked for happened.
    case done

    /// The step's look in `PlanStep`.
    var stepState: PlanStepState {
        switch self {
        case .suggested: .suggested
        case .accepted: .accepted
        case .dismissed: .dismissed
        case .done: .done
        }
    }
}
