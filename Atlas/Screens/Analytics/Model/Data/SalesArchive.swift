//
//  SalesArchive.swift
//  Atlas
//

import Foundation

/// The vendor's subscription facts as kept on this Mac, for every app, and
/// the days already read.
struct SalesArchive: Hashable, Sendable, Codable {
    static let keptDays = 200
    /// What this Atlas understands of a sales file. 2 sorts Apple's event
    /// names by its table, reads refunds by Customer Price, and doesn't
    /// store a day whose report isn't there yet as empty.
    static let currentReader = 2
    /// A day Apple still has no report for after this many days had nothing
    /// to report; before that the file may still come.
    static let settledAfterDays = 4

    var events: [SubscriptionEventFact] = []
    var subscribers: [SubscriberFact] = []
    var active: [ActiveSubscriptionsFact] = []
    /// Days whose event and subscriber reports were read (day numbers).
    var days: Set<Int> = []
    /// Days whose active-subscriptions report was read.
    var activeDays: Set<Int> = []
    /// The reader the facts come from; nil in files saved before it was kept.
    var reader: Int?
    /// Days an older reader read: they count until they're read again.
    var olderDays: Set<Int>?

    var lastDay: AnalyticsDay? { days.max().map(AnalyticsDay.init(number:)) }

    /// Whether `day`'s event and subscriber reports have to be asked for.
    func needsReading(_ day: AnalyticsDay) -> Bool {
        !days.contains(day.number) || olderDays?.contains(day.number) == true
    }

    /// Saved by an Atlas that read these files differently: every day is
    /// asked for again (Apple keeps daily reports for a year), and what's
    /// here counts until its new numbers arrive. Whether anything changed.
    @discardableResult
    mutating func rereadForNewerReader() -> Bool {
        guard (reader ?? 1) < Self.currentReader else { return false }
        reader = Self.currentReader
        olderDays = days.isEmpty ? nil : days
        activeDays.formIntersection(active.map(\.day.number))
        return true
    }

    /// Takes in a read made on `today` (Pacific, like the reports' days).
    mutating func apply(_ download: SalesDownload, today: AnalyticsDay) {
        reader = Self.currentReader
        for day in download.days {
            events.removeAll { $0.day == day }
            subscribers.removeAll { $0.day == day }
            settle(day)
        }
        events += download.events
        subscribers += download.subscribers
        for day in download.activeDays {
            active.removeAll { $0.day == day }
            activeDays.insert(day.number)
        }
        active += download.active
        // No report: nothing happened that day, or it isn't made yet. Only
        // age tells them apart, and what's kept for the day stays.
        let isSettled: (AnalyticsDay) -> Bool = { today.number - $0.number >= Self.settledAfterDays }
        for day in download.missingDays where isSettled(day) {
            settle(day)
        }
        activeDays.formUnion(download.missingActiveDays.filter(isSettled).map(\.number))
        dropOldDays()
    }

    private mutating func settle(_ day: AnalyticsDay) {
        days.insert(day.number)
        olderDays?.remove(day.number)
    }

    private mutating func dropOldDays() {
        guard let last = lastDay else { return }
        let cutoff = last.adding(-Self.keptDays)
        events.removeAll { $0.day < cutoff }
        subscribers.removeAll { $0.day < cutoff }
        active.removeAll { $0.day < cutoff }
        days = days.filter { $0 >= cutoff.number }
        activeDays = activeDays.filter { $0 >= cutoff.number }
        olderDays = olderDays?.filter { $0 >= cutoff.number }
        if olderDays?.isEmpty == true { olderDays = nil }
    }
}
