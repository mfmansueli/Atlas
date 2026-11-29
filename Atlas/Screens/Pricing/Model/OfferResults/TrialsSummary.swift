//
//  TrialsSummary.swift
//  Atlas
//

import Foundation

/// The trials card at the top of Pricing → Results (board 101): since the
/// current introductory offer went live (the last 28 settled days at
/// most), trial starts per download, trial → paid and paid without a
/// trial, the title and why from the first, and how long until it's
/// Fairly sure at today's traffic.
struct TrialsSummary: Hashable, Sendable {
    var title: String
    var why: String
    var tiles: [OfferTile]
    /// "About 6 weeks to Fairly sure at today’s traffic (about 8 downloads a week)."
    var timeToAnswer: TimeToAnswer?
    /// The days counted.
    var period: AnalyticsPeriod
    /// The offer change it reads, nil when it reads the last 28 days of an
    /// offer Atlas didn't push.
    var changeID: OfferResultChange.ID?

    var trialStarts: OfferTile? { tiles.first { $0.metric == .trialStartsPerDownload } }
}
