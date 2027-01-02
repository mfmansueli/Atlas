//
//  SubscriptionLevelPlan.swift
//  Atlas
//

import Foundation

/// One plan in its subscription group's order: the level App Store Connect
/// has for it, and the one it gets once Review & Push is pushed. Level 1
/// offers the most, and plans may share a level.
struct SubscriptionLevelPlan: Identifiable, Hashable, Sendable {
    /// App Store Connect's resource ID, or the change's for a new plan that
    /// waits in Review & Push.
    var id: String
    var name: String
    var productID: String
    /// "1 year".
    var durationText: String
    /// App Store Connect's `groupLevel`; nil when it gave none, and for a
    /// plan it doesn't have yet.
    var current: Int?
    /// The level once what's queued is pushed.
    var level: Int?
    /// Waits in Review & Push: App Store Connect doesn't have it yet.
    var isNew = false
    /// App Review has it now, so Apple may refuse to move it.
    var isWithAppReview = false

    /// A move that waits in Review & Push.
    var isMoving: Bool { !isNew && level != current }
}
