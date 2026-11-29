//
//  GrowPlanRunProgress.swift
//  Atlas
//

import Foundation

/// How far a grow plan's run has come, in four countable units (README-DS
/// §7 v2: progress only from units, never from time): read the overview,
/// read Analytics, check what changed and how it did, write the steps.
/// Each unit is reached when the run calls one of its Atlas tools, so the
/// count moves one unit at a time and never back.
struct GrowPlanRunProgress: Equatable, Sendable {
    enum Unit: Int, CaseIterable, Sendable {
        case overview
        case analytics
        case changes
        case writing

        /// The step list's line: “Read Analytics”.
        var title: String {
            switch self {
            case .overview: String(localized: "Read the overview", comment: "kind:progress-step · a grow plan's run")
            case .analytics: String(localized: "Read Analytics", comment: "kind:progress-step · a grow plan's run")
            case .changes: String(localized: "Check what changed and how it did", comment: "kind:progress-step · a grow plan's run")
            case .writing: String(localized: "Write up to 5 steps", comment: "kind:progress-step · a grow plan's run")
            }
        }

        /// The headline while it's the current one: “Reading Analytics”.
        var working: String {
            switch self {
            case .overview: String(localized: "Reading the overview", comment: "kind:progress-step · a grow plan's run")
            case .analytics: String(localized: "Reading Analytics", comment: "kind:progress-step · a grow plan's run")
            case .changes: String(localized: "Checking what changed", comment: "kind:progress-step · a grow plan's run")
            case .writing: String(localized: "Writing up to 5 steps", comment: "kind:progress-step · a grow plan's run")
            }
        }
    }

    var current: Unit = .overview

    /// The unit a tool belongs to; nil for the ones that don't count.
    static func unit(forTool tool: String) -> Unit? {
        switch tool {
        case "get_overview", "list_apps": .overview
        case "get_analytics_changes", "get_prices", "get_review_risks", "get_release", "get_subscriptions", "get_reviews": .changes
        case "propose_plan": .writing
        default: tool.hasPrefix("get_analytics_") ? .analytics : nil
        }
    }

    /// From a run's activity: the furthest unit its Atlas tools reached.
    static func make(activity: [ClaudeCodeActivity]) -> GrowPlanRunProgress {
        let reached = activity.filter { $0.kind == .atlas }.compactMap { unit(forTool: $0.text) }
        return GrowPlanRunProgress(current: reached.max { $0.rawValue < $1.rawValue } ?? .overview)
    }

    var progress: AIProgress {
        AIProgress(done: current.rawValue + 1, total: Unit.allCases.count)
    }

    /// The step list, each line done, now or later.
    var units: [LoopRunUnit] {
        Unit.allCases.map { unit in
            let state: LoopRunUnit.State = unit.rawValue < current.rawValue ? .done : unit == current ? .now : .later
            return LoopRunUnit(id: unit.rawValue, title: unit.title, state: state)
        }
    }
}
