//
//  SubscriptionLevels.swift
//  Atlas
//

import Foundation

/// The order of plans in a subscription group, with what waits in Review &
/// Push: the levels people move up, down or across between. App Store
/// Connect keeps one `groupLevel` per subscription and its help says level
/// 1 offers the most and that several plans may share one.
struct SubscriptionLevels: Identifiable, Hashable, Sendable {
    /// App Store Connect's group ID; nil for a group the push creates.
    var groupID: String?
    var groupName: String
    /// The highest first, in the catalog's order within a level; new plans
    /// of Review & Push after App Store Connect's.
    var plans: [SubscriptionLevelPlan]

    var id: String { groupID ?? "new." + groupName }

    /// The lowest plans' level: what a new plan starts with, beside them.
    var lowest: Int { plans.compactMap(\.level).max() ?? 1 }

    /// The levels a new plan can take: one the group has, or the next.
    var choicesForNewPlan: ClosedRange<Int> { 1...(plans.isEmpty ? 1 : lowest + 1) }

    /// The levels a plan can move to: as many as there are plans, and the
    /// ones App Store Connect has already.
    var choices: ClosedRange<Int> { 1...max(plans.count, lowest, 1) }

    /// One plan alone has nothing to be above or below.
    var canOrder: Bool { plans.count > 1 }

    func plan(id: String) -> SubscriptionLevelPlan? {
        plans.first { $0.id == id }
    }

    /// The other plans at `level`, by name.
    func names(at level: Int, except id: String? = nil) -> [String] {
        plans.filter { $0.level == level && $0.id != id }.map(\.name)
    }

    /// The plans these levels move from what App Store Connect has.
    func moved(by levels: [String: Int]) -> [SubscriptionLevelPlan] {
        plans.filter { plan in
            guard !plan.isNew, let level = levels[plan.id] else { return false }
            return level != plan.current
        }
    }

    /// What can't be added. A level without plans that App Store Connect
    /// has already is left alone.
    func problems(for levels: [String: Int]) -> [SubscriptionLevelProblem] {
        let last = choices.upperBound
        var problems = plans.compactMap { plan -> SubscriptionLevelProblem? in
            guard let level = levels[plan.id], !choices.contains(level) else { return nil }
            return .outOfRange(plan: plan.name, last: last)
        }
        guard problems.isEmpty else { return problems }
        let wanted = Set(plans.compactMap { levels[$0.id] ?? $0.level })
        let empty = Self.emptyLevels(wanted)
        let today = Self.emptyLevels(Set(plans.compactMap(\.current)))
        problems += empty.filter { !today.contains($0) }.map(SubscriptionLevelProblem.empty)
        return problems
    }

    private static func emptyLevels(_ levels: Set<Int>) -> [Int] {
        guard let last = levels.max(), last > 1 else { return [] }
        return (1..<last).filter { !levels.contains($0) }
    }
}
