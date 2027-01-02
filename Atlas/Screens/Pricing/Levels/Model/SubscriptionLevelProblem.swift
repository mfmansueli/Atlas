//
//  SubscriptionLevelProblem.swift
//  Atlas
//

import Foundation

/// Why an order of plans can't be added as it is: Change Levels shows it
/// under the plans, and the assistants' tools refuse with it.
enum SubscriptionLevelProblem: Hashable, Sendable {
    /// A level below 1, or past the last one the group can have.
    case outOfRange(plan: String, last: Int)
    /// No plan at a level above one that has some.
    case empty(level: Int)

    var message: String {
        switch self {
        case let .outOfRange(plan, last):
            if last == 1 {
                String(localized: "\(plan) can only be at level 1.", comment: "kind:error · the order of plans in a subscription group")
            } else {
                String(localized: "\(plan) can be at level 1 to \(last).", comment: "kind:error · the order of plans in a subscription group")
            }
        case let .empty(level):
            String(localized: "No plan is at level \(level). Put one there, or move the others up.", comment: "kind:error · the order of plans in a subscription group")
        }
    }
}
