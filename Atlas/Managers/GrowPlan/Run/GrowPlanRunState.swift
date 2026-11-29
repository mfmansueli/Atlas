//
//  GrowPlanRunState.swift
//  Atlas
//

import Foundation

/// What a grow plan's card shows (board 99), from the plan Atlas keeps and
/// the app's latest grow plan run: nothing yet, the run at its unit, the
/// run stopped before the plan came (amber, Try Again), or the plan.
///
/// A run newer than the plan wins: while it works the card counts its
/// units; when it fails the card says why. A run the person stopped, or
/// one that ended after its plan arrived, leaves the plan as it was.
enum GrowPlanRunState: Equatable, Sendable {
    case empty
    case running(GrowPlanRunProgress)
    case failed(GrowPlanRunFailure)
    case arrived

    static func make(plan: GrowPlan?, run: ClaudeCodeRun?, appName: String) -> GrowPlanRunState {
        let shownPlan = plan.flatMap { $0.isDismissed ? nil : $0 }
        guard let run, isNewer(run, than: plan) else { return shownPlan == nil ? .empty : .arrived }
        switch run.phase {
        case .starting, .working:
            return .running(GrowPlanRunProgress.make(activity: run.activity))
        case let .failed(failure):
            return .failed(GrowPlanRunFailure(failure: failure, appName: appName))
        case .finished:
            // Finished without propose_plan: nothing arrived.
            return .failed(.noPlan(client: MCPClientKind.claudeCode.title, appName: appName))
        case .stopped:
            return shownPlan == nil ? .empty : .arrived
        }
    }

    /// The run began after the plan it would replace was made.
    static func isNewer(_ run: ClaudeCodeRun, than plan: GrowPlan?) -> Bool {
        guard let plan else { return true }
        return run.startedAt > plan.createdAt
    }

    var isRunning: Bool {
        if case .running = self { return true }
        return false
    }
}
