//
//  GrowPlanRunFailure.swift
//  Atlas
//

import Foundation

/// Why a grow plan's run stopped before the plan came (board 99, amber):
/// the line under “The plan stopped before it was ready.” and the
/// technical words for Show Details.
struct GrowPlanRunFailure: Equatable, Sendable {
    /// “Claude Code stopped with an error; nothing changed in Alba.”
    var reason: String
    var detail: String?

    init(reason: String, detail: String?) {
        self.reason = reason
        self.detail = detail
    }

    init(failure: ClaudeCodeRunFailure, appName: String) {
        reason = String(
            localized: "\(failure.title); nothing changed in \(appName).", comment: "kind:error · a grow plan's run failed; the failure's title first"
        )
        detail = failure.detail
    }

    /// The run ended without sending a plan.
    static func noPlan(client: String, appName: String) -> GrowPlanRunFailure {
        GrowPlanRunFailure(
            reason: String(localized: "\(client) ended without a plan; nothing changed in \(appName).", comment: "kind:error · a grow plan's run"),
            detail: nil
        )
    }

    /// The headline (README-DS §9 error).
    static var title: String {
        String(localized: "The plan stopped before it was ready.", comment: "kind:error · a grow plan's run")
    }
}
