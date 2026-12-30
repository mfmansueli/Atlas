//
//  PeriodArchive.swift
//  Atlas
//

import Foundation

/// One app's weekly and monthly files as kept on this Mac. They answer
/// what the daily ones can't for a small app: which site, link or page
/// brought people. Apple deletes each after 35 days, so every one is kept.
struct PeriodArchive: Hashable, Sendable, Codable {
    /// Days Atlas goes on looking after a file should be there: its reports
    /// don't all arrive on the same day.
    static let lookingDays = 3

    /// The newest first.
    var numbers: [PeriodNumbers] = []
    var instanceIDs: Set<String> = []
    /// By `ReportGranularity.rawValue`: the day it was last looked for.
    var looked: [String: Int] = [:]

    var isEmpty: Bool { numbers.isEmpty }

    func newest(_ granularity: ReportGranularity) -> PeriodNumbers? {
        numbers.first { $0.granularity == granularity }
    }

    /// Which files to look for on `now`'s day: each granularity once a day,
    /// from when its newest file is ready until all of it had time to come.
    /// Listing them takes dozens of requests, so not at every check.
    func due(at now: Date) -> [ReportGranularity] {
        let today = AnalyticsDay(now)
        return ReportGranularity.allCases.filter { granularity in
            guard let last = looked[granularity.rawValue] else { return true }
            let ready = granularity.readyDay(from: granularity.newestReady(on: today))
            return last != today.number && last < ready.number + Self.lookingDays
        }
    }

    /// Takes in a look: every row belongs to its file's week or month, and
    /// a later file replaces an earlier one's numbers.
    mutating func apply(_ download: PeriodDownload, looking granularities: [ReportGranularity], now: Date) {
        for batch in download.batches.sorted(by: { $0.processing < $1.processing }) {
            instanceIDs.insert(batch.instanceID)
            for (first, content) in batch.byPeriod {
                let index = numbers.firstIndex { $0.granularity == batch.granularity && $0.first == first }
                var entry = index.map { numbers[$0] } ?? PeriodNumbers(granularity: batch.granularity, first: first)
                entry.apply(content, of: batch)
                if let index { numbers[index] = entry } else { numbers.append(entry) }
            }
        }
        numbers.sort { ($0.first, $0.granularity.rawValue) > ($1.first, $1.granularity.rawValue) }
        numbers = ReportGranularity.allCases.flatMap { granularity in
            numbers.filter { $0.granularity == granularity }.prefix(granularity.kept)
        }
        guard download.failure == nil, download.remaining == 0 else { return }
        for granularity in granularities { looked[granularity.rawValue] = AnalyticsDay(now).number }
    }

    /// Without the rows of `territories`, in the reports that name one.
    func leavingOut(_ territories: Set<String>) -> PeriodArchive {
        var archive = self
        archive.numbers = numbers.map { entry in
            var entry = entry
            entry.reports = ReportsArchive.rows(entry.reports, without: territories)
            entry.detailed = ReportsArchive.rows(entry.detailed, without: territories)
            return entry
        }
        return archive
    }
}
