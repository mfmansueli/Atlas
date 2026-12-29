//
//  GrowPlanStepAction.swift
//  Atlas
//

import Foundation

/// What a grow plan step's row does on the Overview.
enum GrowPlanStepAction: Hashable, Sendable {
    /// Takes the step on and opens the place where it's done.
    case open
    /// Not Now: the step leaves the list.
    case dismiss
    /// The dismissed step comes back.
    case undo
    /// Change the App…, for a step in the app's code.
    case changeApp
    /// The branch the change is on.
    case showChange
}
