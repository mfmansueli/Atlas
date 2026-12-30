//
//  PushRecord.swift
//  Atlas
//

import Foundation

/// One finished push for one app, as Activity lists it: when, what, how many
/// succeeded or failed, and the changes themselves so "Restore Previous
/// Values" can queue the old values again.
struct PushRecord: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var date: Date
    var appID: StoreApp.ID
    var appName: String
    /// e.g. "Store Page · 24 texts in 8 locales".
    var title: String
    /// The changes that reached App Store Connect.
    var pushed: [PendingChange]
    /// Changes Apple rejected, with its error text, keyed by change id.
    var failures: [PendingChange.ID: String] = [:]
    /// The rejected changes themselves (they stay in the queue too).
    var failedChanges: [PendingChange] = []
    /// A screenshot push: the images, and the sets it replaced and kept.
    var screenshots: ScreenshotPushSummary?
    /// Whether this push changed prices, so Results applies: offers, price
    /// tests and new products alone don't (`PendingChange.isPriceChange`).
    var changedPrices: Bool { pushed.contains(where: \.isPriceChange) }
    /// Whether Results has something to show for it: prices, or an offer
    /// whose trials and paid starts Results reads (board 101).
    var hasResults: Bool { pushed.contains(where: \.hasResults) }

    /// Without a version that was only created for the rest (`ChangeCount`).
    var succeededCount: Int {
        let steps = ChangeCount.versionSteps(in: pushed + failedChanges)
        return pushed.count { !steps.contains($0.id) } + (screenshots?.pushedCount ?? 0)
    }

    var failedCount: Int { failures.count + (screenshots?.failedCount ?? 0) }
    var changeCount: Int { succeededCount + failedCount }

    /// The pushed changes that can be put back, as new pending changes.
    func restoringChanges(at date: Date = .now) -> [PendingChange] {
        pushed.compactMap { $0.restoring(at: date) }
    }
}
