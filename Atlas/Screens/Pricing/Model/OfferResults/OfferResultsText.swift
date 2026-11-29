//
//  OfferResultsText.swift
//  Atlas
//

import Foundation

/// The words of Pricing → Results' trials and offers (board 101,
/// README-DS §9): bounds as "1 in N", never "0%".
enum OfferResultsText {
    /// N of "1 in N" for an upper bound under one half, rounded down so the
    /// words stay true (as `AnalyticsText.fewerThan` does): 9.1% is 1 in 10.
    static func denominator(_ bound: Double) -> Int {
        let whole = Int((1 / max(bound, 1e-9)).rounded(.down))
        let step = whole > 1000 ? 100 : whole > 100 ? 10 : whole > 10 ? 5 : 1
        return max(2, whole / step * step)
    }

    /// "Under 1 in 10": a tile's value for a small count.
    static func under(_ bound: Double) -> String {
        let denominator = AnalyticsText.count(denominator(bound))
        return String(localized: "Under 1 in \(denominator)", comment: "kind:value · the 90% upper bound of a small rate, e.g. 0 of 24")
    }

    /// The trials card's title (≤ 8 words, result first).
    static func trialsTitle(_ reading: OfferReading) -> String {
        guard reading.after.total > 0 else { return String(localized: "Trials", comment: "kind:title") }
        if reading.isTooFew {
            if let bound = OfferReading.bound(reading.after) {
                let denominator = AnalyticsText.count(denominator(bound))
                return String(localized: "Trials: fewer than 1 in \(denominator) start one", comment: "kind:title · a small count's bound, e.g. 0 of 24")
            }
            return String(
                localized: "Trials: \(AnalyticsText.count(reading.after.count)) of \(AnalyticsText.count(reading.after.total)) downloads",
                comment: "kind:title · a small count of trial starts"
            )
        }
        let value = reading.after.value ?? 0
        guard value > 0, value < 0.5 else {
            return String(localized: "Trials: \(AnalyticsText.wholePercent(value)) of downloads start one", comment: "kind:title")
        }
        let every = AnalyticsText.count(Int((1 / value).rounded()))
        return String(localized: "Trials: about 1 in \(every) start one", comment: "kind:title · a measured trial rate, e.g. 13.2%")
    }

    /// "0 of 24 downloads started a trial, Nov 6–24."
    static func trialsWhy(_ fraction: OfferFraction, period: AnalyticsPeriod) -> String {
        String(
            localized: "\(AnalyticsText.count(fraction.count)) of \(AnalyticsText.count(fraction.total)) downloads started a trial, \(period.text).",
            comment: "kind:why · trial starts per download since an offer went live"
        )
    }

    /// "0 of 24 · Nov 25–27 still arriving".
    static func hint(_ fraction: OfferFraction, arriving: AnalyticsPeriod?) -> String {
        guard let arriving else { return fraction.ofText }
        return String(
            localized: "\(fraction.ofText) · \(arriving.text) still arriving",
            comment: "kind:hint · a count, then Apple's newest days that can still rise"
        )
    }

    /// "Day 7 of 28".
    static func day(_ day: Int) -> String {
        // The same pill words as After Changes' (kind:pill).
        String(localized: "Day \(day) of \(OfferWindows.length)")
    }

    /// "Nov 6".
    static func live(_ date: Date) -> String {
        AnalyticsText.day(date)
    }
}
