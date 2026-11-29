//
//  PendingChange+Waiting.swift
//  Atlas
//

import Foundation

// How long a change has waited in Review & Push, for its row: a change
// left for days is easy to forget.
extension PendingChange {
    /// "Waiting 6 days"; nil under a day, when it's still fresh.
    func waitingText(now: Date = .now, calendar: Calendar = .current) -> String? {
        let days = calendar.dateComponents([.day], from: createdAt, to: now).day ?? 0
        guard days >= 1 else { return nil }
        return days == 1
            ? String(localized: "Waiting 1 day", comment: "kind:status · Review & Push row, how long a change has waited")
            : String(localized: "Waiting \(days) days", comment: "kind:status · Review & Push row, how long a change has waited")
    }
}
