//
//  SubscriptionLevelsQueue.swift
//  Atlas
//

import Foundation

/// Queues an order of plans, the same way from Change Levels and the
/// assistants' tool: one change for the plans App Store Connect has, and
/// the level of each new plan inside the change that creates it.
@MainActor
struct SubscriptionLevelsQueue {
    let app: StoreApp
    let queue: ChangeQueue

    /// The changes that now carry the order. The group's own goes when
    /// every plan is back where App Store Connect has it.
    @discardableResult
    func write(
        _ wanted: [String: Int], in levels: SubscriptionLevels, source: ChangeSource, evidence: [String] = [], at date: Date = .now
    ) -> [PendingChange.ID] {
        var written: [PendingChange.ID] = []
        if let change = SubscriptionLevelsChangeBuilder(app: app).change(levels: wanted, in: levels, source: source, evidence: evidence, at: date) {
            queue.upsert(change)
            written.append(change.id)
        } else if let groupID = levels.groupID {
            queue.discard(id: SubscriptionLevelsChangeBuilder.changeID(groupID: groupID))
        }
        for plan in levels.plans where plan.isNew {
            guard let level = wanted[plan.id], level != plan.level, let change = queue.change(id: plan.id) else { continue }
            queue.upsert(NewSubscriptionChangeBuilder.settingLevel(level, in: change))
            written.append(plan.id)
        }
        return written
    }
}
