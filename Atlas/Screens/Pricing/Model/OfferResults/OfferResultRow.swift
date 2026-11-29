//
//  OfferResultRow.swift
//  Atlas
//

import Foundation

/// One line of "Before and after each change" (board 101): a change's
/// metric, when it went live, before, after and the verdict with how sure.
/// A change's first line carries its title; its other metrics follow.
struct OfferResultRow: Identifiable, Hashable, Sendable {
    var changeID: OfferResultChange.ID
    var metric: OfferMetric
    /// The change's title, on its first line only.
    var title: String?
    /// "Nov 6", or "Not pushed".
    var live: String?
    /// "in Review & Push".
    var liveNote: String?
    var before: OfferFraction?
    /// "no offer before".
    var beforeNote: String?
    var after: OfferFraction?
    /// "no offer after".
    var afterNote: String?
    var verdict: Verdict?
    var howSure: HowSure?
    /// "Day 7 of 28" while too early.
    var verdictNote: String?
    /// Days read of 28 since it went live; nil while queued.
    var day: Int?
    /// Paid per download: what the change is for.
    var isWhatMatters = false
    /// Restore… applies: worse where it matters, and Atlas can put the old
    /// values back.
    var canRestore = false

    var id: String { "\(changeID).\(metric.rawValue)" }

    /// "Trial starts per download", or "Paid per download · what matters".
    var metricText: String {
        guard isWhatMatters else { return metric.label }
        return String(localized: "\(metric.label) · what matters", comment: "kind:label · the metric a change is judged by")
    }

    var beforeText: String { before.map(OfferReading.text) ?? "—" }
    var afterText: String { after.map(OfferReading.text) ?? "—" }

    /// VoiceOver: "Trial starts per download, before —, after under 1 in
    /// 10, Too few, Not very sure".
    var accessibilityText: String {
        var parts = [title, metricText, live].compactMap(\.self)
        parts.append(String(localized: "before \(beforeText), after \(afterText)", comment: "kind:accessibility-label"))
        if let verdict { parts.append(verdict.word) }
        if let howSure { parts.append(howSure.word) }
        if let verdictNote { parts.append(verdictNote) }
        return parts.joined(separator: ", ")
    }
}
