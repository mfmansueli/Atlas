//
//  ResultEntry.swift
//  Atlas
//

import Foundation

/// One row of Results (README-DS §18.4, board 98): a pushed change, how it
/// does since it went live, and what to decide. Same row as Next up: lead
/// with the section's symbol · title (result first) · why (the numbers) ·
/// the context lines · Keep / Restore… when it's worse.
struct ResultEntry: Identifiable, Hashable, Sendable {
    enum Stage: Hashable, Sendable {
        /// Pushed, not live yet: waits for `version`'s review.
        case waiting(version: String)
        /// Live; `reading` says which day.
        case live(ResultReading)
    }

    var change: MeasuredChange
    var stage: Stage
    /// nil for a price after its first week, which Pricing → Results reads.
    var verdict: Verdict?
    var howSure: HowSure?
    var title: String
    var why: String
    /// Live changes in the same days, every change counted: "290 other
    /// changes went live in these days".
    var otherChanges = 0
    /// "Where screenshots didn’t change: 4% → 4%".
    var comparison: String?
    /// Worse, not kept yet, and something to put back.
    var canRestore = false
    /// The person chose Keep.
    var isKept = false
    /// The result itself, for the detail's chart.
    var result: ChangeResult?

    var id: String { change.id }

    var reading: ResultReading? {
        if case let .live(reading) = stage { return reading }
        return nil
    }

    var isWaiting: Bool {
        if case .waiting = stage { return true }
        return false
    }

    /// Worse and undecided: Keep or Restore….
    var needsDecision: Bool { verdict == .worse && !isKept && reading?.hasFirstReading == true }

    var systemImage: String {
        switch change.kind {
        case .searchText, .pageText: AppWorkspaceSection.storePage.systemImage
        case .screenshots: AppWorkspaceSection.screenshots.systemImage
        case .prices: AppWorkspaceSection.subscriptionPricing.systemImage
        case .inAppTexts: "text.bubble"
        }
    }

    var tone: NextUpLeadTone {
        switch verdict {
        case .better: .ok
        case .worse: .warn
        case .waitingToGoLive, .waiting: .accent
        default: .neutral
        }
    }

    /// "Other changes went live in these days" in a sentence, or nil.
    var otherChangesText: String? {
        switch otherChanges {
        case 0: nil
        case 1: String(localized: "1 other change went live in these days", comment: "kind:hint · Results row")
        default: String(localized: "\(otherChanges) other changes went live in these days", comment: "kind:hint · Results row")
        }
    }

    /// "Search taps halved since the new screenshots. Worse, not very
    /// sure. Day 12 of 28".
    var accessibilityText: String {
        var parts = [title]
        // VerdictPill's words, without its main actor.
        if let verdict { parts.append(howSure.map { "\(verdict.word), \($0.word)" } ?? verdict.word) }
        if let reading { parts.append(reading.dayText) }
        return parts.joined(separator: ". ")
    }
}
