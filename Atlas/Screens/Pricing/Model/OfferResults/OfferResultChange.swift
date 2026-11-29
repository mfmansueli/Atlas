//
//  OfferResultChange.swift
//  Atlas
//

import Foundation

/// One offer or price change Results reads (board 101): pushed, with when
/// it went live, or still waiting in Review & Push.
struct OfferResultChange: Identifiable, Hashable, Sendable {
    /// The pending change's ID and its push's (`<change>@<push UUID>`); a
    /// push's prices for one product share `price.<product>@<push UUID>`.
    /// Queued changes keep the pending change's ID alone.
    var id: String
    var kind: OfferResultChangeKind
    /// "Lumen Plus Annual: Free for 1 week".
    var title: String
    /// The subscription it's on, whose trials it counts.
    var product: PricingProduct?
    /// The countries it changed (prices); empty for everywhere.
    var territories: [Territory] = []
    /// When it went live (or goes live); nil while queued.
    var live: Date?
    /// Live from the start of `live`'s day (an offer's start, an end day).
    var isScheduled = false
    /// There was an offer before it, so trials can be compared.
    var hadOfferBefore = true
    /// There's an offer after it (not ended or deleted).
    var hasOfferAfter = true
    /// The pushed changes, for Restore; empty while queued.
    var pushed: [PendingChange] = []

    var isQueued: Bool { live == nil }

    /// The countries as App Analytics and Sales and Trends name them
    /// (alpha-2); nil for everywhere.
    var territoryCodes: Set<String>? {
        territories.isEmpty ? nil : Set(territories.map(\.alpha2))
    }

    /// The windows either side of when it went live.
    var windows: OfferWindows? {
        live.map { OfferWindows(live: $0, scheduled: isScheduled) }
    }

    /// What Restore… queues: the old values of what was pushed, when Atlas
    /// can put them back.
    var restoring: [PendingChange] {
        pushed.compactMap { $0.restoring() }
    }
}
