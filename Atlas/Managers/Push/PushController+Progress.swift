//
//  PushController+Progress.swift
//  Atlas
//

import Foundation

/// How far a push got: counts, the bar and the sheet's title and subtitle.
extension PushController {
    /// What the counts are of: every change it sends, without the versions
    /// that are only created for others of them, or for its screenshots
    /// (`ChangeCount`). One that wasn't created is counted: it's what
    /// failed.
    var countedItems: [PushItem] {
        let steps = versionSteps
        return steps.isEmpty ? items : items.filter { !steps.contains($0.id) }
    }

    /// The items that are a step and not a change.
    var versionSteps: Set<PushItem.ID> {
        ChangeCount.versionSteps(in: items.map(\.change), imagesWaitFor: screenshots.run?.creationIDs ?? [])
            .subtracting(items.lazy.filter(\.status.isFailure).map(\.id))
    }

    var totalCount: Int { countedItems.count }
    var doneCount: Int { countedItems.count { $0.status == .done } }
    var failedCount: Int { items.count { $0.status.isFailure } }
    var finishedCount: Int { countedItems.count { $0.status.isFinished } }
    var progress: Double { items.isEmpty ? 0 : Double(finishedCount) / Double(items.count) }
    var isRunning: Bool { phase == .running }
    /// Whether this push changed prices, so "View Results" applies: an
    /// offer-only push doesn't (`PendingChange.isPriceChange`).
    var changedPrices: Bool {
        items.contains { $0.status == .done && $0.change.isPriceChange }
    }

    /// Whether "View Results" applies: prices, or an introductory or other
    /// subscription offer whose trials Results reads (board 101).
    var hasResults: Bool {
        items.contains { $0.status == .done && $0.change.hasResults }
    }

    var title: String {
        switch phase {
        case .idle, .running:
            return totalCount == 1 ? String(localized: "Pushing 1 change") : String(localized: "Pushing \(totalCount) changes")
        case .finished:
            guard failedCount > 0 else { return String(localized: "\(doneCount) pushed") }
            return String(localized: "\(doneCount) pushed · \(failedCount) failed")
        }
    }

    var subtitle: String {
        switch phase {
        case .idle, .running:
            let sent = String(localized: "\(finishedCount) of \(totalCount) sent")
            let failed = failedCount > 0 ? String(localized: " · \(failedCount) failed") : ""
            return sent + failed + String(localized: " · up to \(PushSchedule.concurrentChanges) at once")
        case .finished:
            if failedCount > 0 { return String(localized: "Failed changes stay here. Retry them or fix them first.") }
            let notSent = countedItems.count { !$0.status.isFailure && $0.status != .done }
            if notSent > 0 { return String(localized: "\(notSent) not sent. They stay in Review & Push.") }
            return String(localized: "Everything reached App Store Connect.")
        }
    }
}
