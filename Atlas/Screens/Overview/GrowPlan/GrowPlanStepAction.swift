//
//  GrowPlanStepAction.swift
//  Atlas
//

import Foundation

/// What a grow plan step's buttons do (board 99).
enum GrowPlanStepAction: Hashable {
    case accept
    case dismiss
    case undo
    /// Answer…: a step that blocks App Review opens where it's answered.
    case answer
    /// Change the App…: the step is a change in the app's code.
    case changeApp
    /// Open: the change to the app's code made for the step.
    case showChange
}
