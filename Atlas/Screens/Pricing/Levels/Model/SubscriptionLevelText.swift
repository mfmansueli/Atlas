//
//  SubscriptionLevelText.swift
//  Atlas
//

import Foundation

/// How a plan's level reads on its card, its Details tab, the sheets and
/// Review & Push.
enum SubscriptionLevelText {
    /// "Level 1".
    static func level(_ level: Int) -> String {
        String(localized: "Level \(level)", comment: "kind:label · a plan's level in its subscription group, 1 offers the most")
    }

    /// "Level 1", or "Not set" when App Store Connect gave none.
    static func value(_ level: Int?) -> String {
        level.map(self.level) ?? String(localized: "Not set", comment: "kind:value · a plan's level in its subscription group")
    }

    /// "Level 2 · below Lumen Plus Family": its place among the others.
    static func place(_ plan: SubscriptionLevelPlan, in levels: SubscriptionLevels) -> String {
        guard let level = plan.level else { return value(nil) }
        let text = self.level(level)
        let same = levels.names(at: level, except: plan.id)
        if !same.isEmpty { return "\(text) · \(String(localized: "same as \(list(same))", comment: "kind:value · plans at the same level"))" }
        if let above = levels.plans.compactMap(\.level).filter({ $0 < level }).max() {
            return "\(text) · \(String(localized: "below \(list(levels.names(at: above)))", comment: "kind:value · the plans one level up"))"
        }
        if let below = levels.plans.compactMap(\.level).filter({ $0 > level }).min() {
            return "\(text) · \(String(localized: "above \(list(levels.names(at: below)))", comment: "kind:value · the plans one level down"))"
        }
        return text
    }

    /// A new plan's choice: "Level 1 · same as Lumen Plus Annual", "Level 2
    /// · below the others".
    static func choice(_ level: Int, in levels: SubscriptionLevels) -> String {
        let same = levels.names(at: level)
        guard same.isEmpty else {
            return "\(self.level(level)) · \(String(localized: "same as \(list(same))", comment: "kind:value · plans at the same level"))"
        }
        guard levels.plans.contains(where: { ($0.level ?? .max) < level }) else { return self.level(level) }
        return "\(self.level(level)) · \(String(localized: "below the others", comment: "kind:value · a new plan's level"))"
    }

    /// What the order means for the people subscribed (Apple's help:
    /// upgrades start at once with a refund of the rest, downgrades at the
    /// next renewal).
    static var subscribers: String {
        String(
            localized: "Moving up starts right away, with unused time refunded. Moving down waits for the next renewal.",
            comment: "kind:description · what a subscription group's levels decide for subscribers"
        )
    }

    private static func list(_ names: [String]) -> String {
        names.formatted(.list(type: .and))
    }
}
