//
//  TimeToAnswer.swift
//  Atlas
//

import Foundation

/// How long until a reading is Fairly sure at today's traffic (README-DS
/// §18.7): "About 6 weeks to Fairly sure at today’s traffic (about 8
/// downloads a week)." Each week adds today's downloads, at the rate read
/// so far (the bound, while there are fewer than 3 events: the soonest it
/// could be); the first week whose reading leaves Too few and is at least
/// Fairly sure, against before when there's a before, is the answer.
struct TimeToAnswer: Hashable, Sendable {
    /// Looked ahead this far; past it, "More than a year".
    static let maximumWeeks = 52

    /// Nil when no week within a year gets there.
    var weeks: Int?
    var downloadsPerWeek: Double

    /// Nil when the reading is already answered, isn't per download, or
    /// there's no traffic to wait for.
    static func estimate(_ reading: OfferReading, downloadsPerWeek: Double?) -> TimeToAnswer? {
        guard let downloadsPerWeek, downloadsPerWeek > 0, !reading.isAnswered, let rate = guessedRate(reading.after) else { return nil }
        for weeks in 1...maximumWeeks {
            let total = reading.after.total + Int((downloadsPerWeek * Double(weeks)).rounded())
            let count = Int((rate * Double(total)).rounded())
            if OfferReading(after: OfferFraction(count: count, total: total), before: reading.before).isAnswered {
                return TimeToAnswer(weeks: weeks, downloadsPerWeek: downloadsPerWeek)
            }
        }
        return TimeToAnswer(weeks: nil, downloadsPerWeek: downloadsPerWeek)
    }

    /// The rate so far, or under 3 events the 90% upper bound.
    static func guessedRate(_ fraction: OfferFraction) -> Double? {
        guard fraction.total > 0 else { return nil }
        if fraction.count >= AnalyticsStatistics.minimumCount { return fraction.value }
        let bound = AnalyticsStatistics.upperBound(count: max(fraction.count, 0), total: fraction.total)
        return bound < 1 ? bound : nil
    }

    /// The hint under the tiles.
    var text: String {
        let traffic = trafficText
        guard let weeks else {
            return String(localized: "More than a year to Fairly sure at today’s traffic (\(traffic)).", comment: "kind:hint · time to an answer")
        }
        if weeks == 1 {
            return String(localized: "About 1 week to Fairly sure at today’s traffic (\(traffic)).", comment: "kind:hint · time to an answer")
        }
        if weeks <= 8 {
            return String(localized: "About \(weeks) weeks to Fairly sure at today’s traffic (\(traffic)).", comment: "kind:hint · time to an answer")
        }
        let months = max(2, Int((Double(weeks) / 4.345).rounded()))
        return String(localized: "About \(months) months to Fairly sure at today’s traffic (\(traffic)).", comment: "kind:hint · time to an answer")
    }

    /// "about 8 downloads a week".
    private var trafficText: String {
        let perWeek = Int(downloadsPerWeek.rounded())
        if perWeek < 1 { return String(localized: "under 1 download a week", comment: "kind:hint · today's traffic") }
        if perWeek == 1 { return String(localized: "about 1 download a week", comment: "kind:hint · today's traffic") }
        return String(localized: "about \(AnalyticsText.count(perWeek)) downloads a week", comment: "kind:hint · today's traffic")
    }
}
