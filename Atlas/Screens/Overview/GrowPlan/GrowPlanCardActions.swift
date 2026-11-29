//
//  GrowPlanCardActions.swift
//  Atlas
//

import Foundation

/// What the grow plan card's buttons do, given by where it's shown
/// (Overview, the Autopilot bar, DEBUG scenes).
@MainActor
struct GrowPlanCardActions {
    /// Make a Grow Plan, Try Again.
    var start: () -> Void
    var step: (GrowPlanStep, GrowPlanStepAction) -> Void
    var acceptPlan: () -> Void
    var dismissPlan: () -> Void
}
