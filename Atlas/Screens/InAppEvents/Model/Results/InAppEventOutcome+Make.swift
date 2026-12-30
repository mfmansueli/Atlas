//
//  InAppEventOutcome+Make.swift
//  Atlas
//

import Foundation

extension InAppEventOutcome {
    /// Apple says a day's store-page numbers are complete within this many days.
    private static let arrivingDays = AnalyticsDataset.arrivingDays

    /// How `event` did over the days its card was on the App Store.
    ///
    /// Apple's Standard reports count everyone but don't name the event, so
    /// they're this event's only on days no other event of the app was on.
    /// On days with another one, only the Detailed reports can tell: they
    /// name the event's page and leave out groups under 5 people.
    static func make(_ event: InAppEvent, among events: [InAppEvent], archive: EngagementArchive) -> InAppEventOutcome {
        guard let period = days(of: event) else { return .gap(.notKept) }
        guard let first = archive.firstDay, let last = archive.lastDay else { return .gap(.noReports) }
        if period.first > last { return .gap(.arriving) }
        if period.last < first { return .gap(.notKept) }
        let others = events.filter { $0.id != event.id && $0.state.wasOnTheStore }.compactMap { other in
            days(of: other).map { (name: other.referenceName, period: $0) }
        }
        let shared = Set(period.days.filter { day in others.contains { $0.period.contains(day) } })
        let alone = period.days.filter { !shared.contains($0) }
        // A day without a row at all is a quiet one, not a missing file,
        // for an app this size.
        let missing = EngagementFact.missingDays(archive.facts)
        let seen = Set(archive.facts.map(\.day))
        let read = Set(alone.filter { day in
            archive.hasReadEvents(on: day) || (day >= first && day <= last && !seen.contains(day) && !missing.contains(day))
        })
        var facts = (archive.eventFacts ?? []).filter { read.contains($0.day) }
        let names = names(of: event, notIn: events)
        let named = (archive.eventPageFacts ?? []).filter { shared.contains($0.day) && names.contains(key($0.title)) }
        facts += named
        if read.isEmpty, named.isEmpty {
            let overlap = others.first { other in shared.contains { other.period.contains($0) } }
            if let overlap, alone.isEmpty { return .gap(.overlaps(overlap.name)) }
            return .gap(period.last > last.adding(-arrivingDays) ? .arriving : .notKept)
        }
        return .counted(results(facts, period: period, missing: alone.count - read.count, shared: shared.count, through: last))
    }

    /// The days its card showed: from when it was published to its end, in
    /// Apple's days (UTC), over every schedule.
    static func days(of event: InAppEvent) -> AnalyticsPeriod? {
        let starts = event.schedules.compactMap { $0.publishStart ?? $0.eventStart }
        guard let start = starts.min(), let end = event.schedules.compactMap(\.eventEnd).max(), end > start else { return nil }
        // An event that ends at midnight wasn't on during the day it starts.
        return AnalyticsPeriod(first: AnalyticsDay(start), last: AnalyticsDay(end.addingTimeInterval(-1)))
    }

    /// The names its page can carry in Apple's reports: its name in each
    /// language, without the ones another event has too.
    private static func names(of event: InAppEvent, notIn events: [InAppEvent]) -> Set<String> {
        func names(_ event: InAppEvent) -> Set<String> {
            Set(event.localizations.map { key($0.name) }).union([key(event.referenceName)]).subtracting([""])
        }
        return events.filter { $0.id != event.id }.reduce(names(event)) { $0.subtracting(names($1)) }
    }

    /// Apple says the values of its reports aren't case sensitive.
    private static func key(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func results(
        _ facts: [InAppEventFact], period: AnalyticsPeriod, missing: Int, shared: Int, through: AnalyticsDay
    ) -> InAppEventResults {
        let total = facts.reduce(into: InAppEventFact(day: period.first)) { $0.add($1) }
        var notes = [String(
            localized: "From Apple’s App Analytics, \(period.text).", comment: "kind:hint · an ended event's results"
        )]
        if period.last > through.adding(-arrivingDays) {
            notes.append(String(localized: "The newest days can still rise.", comment: "kind:hint · an ended event's results"))
        } else if missing > 0 {
            notes.append(String(localized: "Missing from the files Atlas read: \(missing) of its \(period.length) days.", comment: "kind:hint · an ended event's results"))
        }
        if shared > 0 {
            notes.append(String(
                localized: "Another event ran on \(shared) of its days: those count only groups of 5 people or more.",
                comment: "kind:hint · an ended event's results"
            ))
        }
        let extras = [
            total.redownloads > 0
                ? String(localized: "Downloaded again: \(AnalyticsText.count(total.redownloads)).", comment: "kind:hint · an ended event's results") : nil,
            total.reminders > 0
                ? String(localized: "Reminders set: \(AnalyticsText.count(total.reminders)).", comment: "kind:hint · an ended event's results") : nil,
        ].compactMap(\.self)
        return InAppEventResults(
            pageViews: total.pageViews, opens: total.opens, downloads: total.downloads, note: (notes + extras).joined(separator: " "),
            redownloads: total.redownloads, reminders: total.reminders, isPartial: missing > 0 || shared > 0
        )
    }
}
