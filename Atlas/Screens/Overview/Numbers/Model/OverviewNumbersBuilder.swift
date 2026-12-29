//
//  OverviewNumbersBuilder.swift
//  Atlas
//

import Foundation

/// Writes the three numbers (README-DS §19). Under about 20 downloads a
/// rate would move by chance, so it says "Too early" instead.
struct OverviewNumbersBuilder {
    var facts: OverviewNumberFacts
    var appName: String

    static let minimumDownloads = TwoPathReport.minimumDownloads

    /// "Nov 6–27", or "Since Nov 27" in the first weeks.
    var period: String {
        guard !facts.isNew else {
            return String(localized: "Since \(AnalyticsText.day(facts.first))", comment: "kind:section-summary · Overview, the numbers’ first day")
        }
        return (facts.first..<facts.last).formatted(Date.IntervalFormatStyle(timeZone: .gmt).month(.abbreviated).day())
    }

    var tiles: [OverviewNumberTileContent] {
        facts.sellsSubscriptions ? [downloads, pageOpens, trials] : [downloads, pageOpens]
    }

    private var isTooEarly: Bool {
        facts.downloads.map { $0 < Self.minimumDownloads } ?? false
    }

    private func unread(_ kind: OverviewNumberTileContent.Kind, _ reason: String? = nil) -> OverviewNumberTileContent {
        OverviewNumberTileContent(
            kind: kind, value: OverviewNumberTileContent.unread,
            caption: reason ?? String(localized: "Apple hasn’t sent this number yet", comment: "kind:hint · an Overview number that couldn’t be read"),
            isQuiet: true
        )
    }

    private func tooEarly(_ kind: OverviewNumberTileContent.Kind) -> OverviewNumberTileContent {
        OverviewNumberTileContent(
            kind: kind, value: String(localized: "Too early", comment: "kind:status · an Overview number, too few downloads"),
            caption: String(localized: "Shows after about \(Self.minimumDownloads) downloads", comment: "kind:hint · an Overview number, too few downloads"),
            isQuiet: true
        )
    }

    // MARK: - Downloads

    private var downloads: OverviewNumberTileContent {
        guard let count = facts.downloads else { return unread(.downloads) }
        return OverviewNumberTileContent(kind: .downloads, value: AnalyticsText.count(count), caption: downloadsCaption(count))
    }

    private func downloadsCaption(_ count: Int) -> String {
        if count > 0, isTooEarly, facts.isNew { return String(localized: "Your first ones", comment: "kind:hint · Overview, an app’s first downloads") }
        guard count >= Self.minimumDownloads, let search = facts.searchDownloads, search > 0 else {
            return String(localized: "People who got \(appName) for the first time", comment: "kind:hint · Overview, the downloads number")
        }
        let share = Double(search) / Double(count)
        if (0.45...0.55).contains(share) { return String(localized: "Half came from App Store search", comment: "kind:hint · Overview, the downloads number") }
        return String(
            localized: "\(AnalyticsText.wholePercent(min(share, 1))) came from App Store search", comment: "kind:hint · Overview, the downloads number"
        )
    }

    // MARK: - The page

    private var pageOpens: OverviewNumberTileContent {
        guard facts.downloads != nil else { return unread(.pageOpens) }
        guard !isTooEarly else { return tooEarly(.pageOpens) }
        guard let search = facts.search else { return unread(.pageOpens) }
        let value = AnalyticsText.wholePercent(search.rate)
        let old = search.before.map(AnalyticsText.wholePercent)
        guard let before = search.before, let old, old != value else {
            return OverviewNumberTileContent(
                kind: .pageOpens, value: value,
                caption: String(localized: "of people who saw \(appName) in App Store search", comment: "kind:description · Overview, after a rate like 7%")
            )
        }
        let since = search.change.map { String(localized: "since \($0)", comment: "kind:hint · Overview, after “Fell by half”; e.g. “since the new screenshots”") }
            ?? String(localized: "in 28 days", comment: "kind:hint · Overview, after “Fell by half”")
        let ratio = before > 0 ? search.rate / before : 1
        if ratio < 1 {
            return OverviewNumberTileContent(
                kind: .pageOpens, value: value, oldValue: old,
                warning: ratio <= 0.55
                    ? String(localized: "Fell by half", comment: "kind:status · Overview, a number that went down")
                    : String(localized: "Fell", comment: "kind:status · Overview, a number that went down; then “since the new screenshots”"),
                caption: since
            )
        }
        let wentUp = ratio >= 1.9
            ? String(localized: "Doubled", comment: "kind:status · Overview, a number that went up; then “since the new screenshots”")
            : String(localized: "Went up", comment: "kind:status · Overview, a number that went up; then “since the new screenshots”")
        return OverviewNumberTileContent(kind: .pageOpens, value: value, oldValue: old, caption: "\(wentUp) \(since)")
    }

    // MARK: - Free trials

    private var trials: OverviewNumberTileContent {
        guard facts.canReadSales else {
            return unread(.trials, String(localized: "Atlas can’t read your sales yet", comment: "kind:hint · an Overview number that couldn’t be read"))
        }
        guard let downloads = facts.downloads, let trials = facts.trials else { return unread(.trials) }
        guard !isTooEarly else { return tooEarly(.trials) }
        return OverviewNumberTileContent(
            kind: .trials,
            value: String(
                localized: "\(AnalyticsText.count(trials)) of \(AnalyticsText.count(downloads))",
                comment: "kind:other · Overview, how many started a free trial; e.g. “0 of 24”"
            ),
            caption: String(localized: "people who downloaded \(appName)", comment: "kind:hint · Overview, after “0 of 24”")
        )
    }
}
