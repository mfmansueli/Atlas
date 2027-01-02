//
//  SubscriptionLevelsChangeBuilder.swift
//  Atlas
//

import Foundation

/// A new order of plans in a subscription group as one Review & Push
/// change, "New order of plans in Lumen Plus", with each plan that moves:
/// "Lumen Plus Monthly: Level 1 → Level 2". Apple has no request for a
/// whole order, so it's one `PATCH /v1/subscriptions/{id}` `{groupLevel}`
/// per plan (`SubscriptionLevelWrite`); plans that stay aren't sent.
/// Restoring sends the old levels back.
struct SubscriptionLevelsChangeBuilder {
    let app: StoreApp

    static let idPrefix = "subscriptionLevels."

    /// `subscriptionLevels.<groupID>`: a later order replaces the queued one.
    static func changeID(groupID: String) -> PendingChange.ID {
        idPrefix + groupID
    }

    static func owns(_ change: PendingChange) -> Bool {
        change.id.hasPrefix(idPrefix)
    }

    /// The levels a change sets, by App Store Connect's subscription ID.
    static func levels(in change: PendingChange) -> [String: Int] {
        let writes = change.requests.compactMap(SubscriptionLevelWrite.init).map { ($0.subscriptionID, $0.level) }
        return Dictionary(writes, uniquingKeysWith: { $1 })
    }

    /// The change for these levels (by plan), or nil when no plan moves.
    /// New plans of Review & Push aren't in it: their level goes with them
    /// (`NewSubscriptionChangeBuilder.settingLevel`).
    func change(
        levels wanted: [String: Int], in levels: SubscriptionLevels, source: ChangeSource = .you, evidence: [String] = [], at date: Date = .now
    ) -> PendingChange? {
        let moved = levels.moved(by: wanted)
        guard let groupID = levels.groupID, !moved.isEmpty else { return nil }
        let id = Self.changeID(groupID: groupID)
        let moves = moved.map { plan in
            SubscriptionLevelWrite.Move(id: plan.id, name: plan.name, old: plan.current, new: wanted[plan.id] ?? 1)
        }
        let back = moves.compactMap { move in move.old.map { SubscriptionLevelWrite.Move(id: move.id, name: move.name, old: move.new, new: $0) } }
        var change = PendingChange(
            id: id,
            appID: app.id,
            section: .subscriptionPricing,
            group: String(localized: "Subscription Group · \(levels.groupName)", comment: "kind:title · Review & Push heading"),
            title: String(localized: "Order of plans", comment: "kind:change-title"),
            oldValue: Self.summary(moves.map { ($0.name, $0.old) }),
            newValue: Self.summary(moves.map { ($0.name, $0.new) }),
            source: source,
            blockedReason: levels.problems(for: wanted).first?.message,
            requests: SubscriptionLevelWrite.requests(for: moves),
            // One plan without a level before can't go back to none.
            restoreRequests: back.count == moves.count ? SubscriptionLevelWrite.requests(for: back) : [],
            createdAt: date
        )
        var fields = moves.map { move in
            PendingChangePart(
                id: move.id, title: move.name, oldValue: SubscriptionLevelText.value(move.old), newValue: SubscriptionLevelText.level(move.new),
                source: source
            )
        }
        if !evidence.isEmpty {
            fields.append(PendingChangePart(
                id: "evidence", title: String(localized: "Found in"), oldValue: "", newValue: evidence.joined(separator: "\n"), source: source
            ))
        }
        change.creation = PendingCreation(
            id: id, title: String(localized: "New order of plans in \(levels.groupName)", comment: "kind:change-title"),
            detail: SubscriptionLevelText.subscribers, source: source, fields: fields
        )
        return change
    }

    /// "Lumen Plus Annual: Level 1, Lumen Plus Monthly: Level 2".
    private static func summary(_ plans: [(name: String, level: Int?)]) -> String {
        plans.map { "\($0.name): \(SubscriptionLevelText.value($0.level))" }.joined(separator: ", ")
    }
}
