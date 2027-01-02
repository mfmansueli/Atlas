//
//  ReportsArchive.swift
//  Atlas
//

import Foundation

/// One app's newer reports as kept on this Mac: their facts, which files
/// they came from, and where each report stands. As with the funnel's
/// reports, a later file replaces an earlier one's numbers for the same
/// day, never adds to them.
///
/// Totals come from the Standard files, which count everyone. The Detailed
/// ones name the product page, referrer and campaign but leave out rows
/// under 5 people, so they're kept apart and only split numbers by those
/// three (`byPage`).
/// https://developer.apple.com/documentation/analytics-reports/privacy
struct ReportsArchive: Hashable, Sendable, Codable {
    /// Days kept: enough for 90 days against the 90 before.
    static let keptDays = 200
    /// 2 reads the Standard files for totals; 1 read only the Detailed ones.
    static let currentReader = 2

    /// Everyone's rows, by `AppleReportKind.rawValue`.
    var facts: [String: [ReportFact]] = [:]
    /// The Detailed files' rows, by `AppleReportKind.rawValue`; nil in
    /// files saved before they were kept apart.
    var detailed: [String: [ReportFact]]?
    /// "kind|day" (Standard) or "kind|detailed|day" → the processing day
    /// its numbers came from.
    var processed: [String: Int] = [:]
    var instanceIDs: Set<String> = []
    /// The reader the files were read with; nil in archives saved before it
    /// was kept (reader 1).
    var reader: Int?
    /// "kind|day" of the totals that still come from a Detailed file read by
    /// an older Atlas. They count until Apple's Standard file replaces them,
    /// and say so (`detailedOnlyDays`).
    var detailedTotals: Set<String>?
    /// By `AppleReportKind.rawValue`.
    var progress: [String: ReportProgress] = [:]
    /// When Atlas first looked for these reports for this app.
    var firstChecked: Date?
    /// When a check last read what Apple lists. Nil in files written
    /// before Atlas kept it.
    var lastChecked: Date?
    /// The versions people have, set as the archive is read; the only thing
    /// here that isn't saved.
    var released = ReleasedVersions()

    private enum CodingKeys: String, CodingKey {
        case facts, detailed, processed, instanceIDs, reader, detailedTotals, progress, firstChecked, lastChecked
    }

    var isEmpty: Bool { facts.values.allSatisfy(\.isEmpty) }

    func records(_ kind: AppleReportKind) -> [ReportRecord] {
        (facts[kind.rawValue] ?? []).map { ReportRecord(kind: kind, fact: $0) }
    }

    func progress(_ kind: AppleReportKind) -> ReportProgress {
        progress[kind.rawValue] ?? ReportProgress()
    }

    func hasRows(_ kind: AppleReportKind) -> Bool {
        !(facts[kind.rawValue] ?? []).isEmpty
    }

    /// The same reports read through their Detailed files, to split them by
    /// product page, referrer or campaign. Never for totals.
    var byPage: ReportsArchive {
        var archive = self
        for kind in AppleReportKind.allCases where kind.namesPages {
            archive.facts[kind.rawValue] = detailed?[kind.rawValue] ?? []
        }
        archive.detailedTotals = nil
        return archive
    }

    /// The days of `period` whose `kind` totals come from a Detailed file,
    /// so rows under 5 people are missing from them.
    func detailedOnlyDays(_ kind: AppleReportKind, in period: AnalyticsPeriod? = nil) -> [AnalyticsDay] {
        guard let detailedTotals, !detailedTotals.isEmpty else { return [] }
        let days = Set((facts[kind.rawValue] ?? []).map(\.day)).filter { detailedTotals.contains(Self.key(kind, $0, isDetailed: false)) }
        return days.filter { period?.contains($0) ?? true }.sorted()
    }

    /// Saved by an Atlas that read only the Detailed files: they become the
    /// split by page, and stay as marked totals until Apple's Standard file
    /// for the day arrives. Every instance is read again. Whether anything
    /// has to be read again.
    @discardableResult
    mutating func rereadForNewerReader() -> Bool {
        guard (reader ?? 1) < Self.currentReader else { return false }
        let lostSplit = lostSplit
        reader = Self.currentReader
        guard !instanceIDs.isEmpty || !isEmpty else { return false }
        instanceIDs = []
        guard !lostSplit else {
            keepTotalsWithoutSplit()
            return true
        }
        var marked: Set<String> = []
        for kind in AppleReportKind.allCases where kind.namesPages {
            guard let rows = facts[kind.rawValue], !rows.isEmpty else { continue }
            detailed = (detailed ?? [:]).merging([kind.rawValue: rows]) { $1 }
            for day in Set(rows.map(\.day)) {
                let key = Self.key(kind, day, isDetailed: false)
                processed[Self.key(kind, day, isDetailed: true)] = processed[key]
                processed[key] = nil
                marked.insert(key)
            }
            facts[kind.rawValue] = ReportFact.merged(rows.map { $0.withoutDetails(kind) })
        }
        detailedTotals = marked.isEmpty ? nil : marked
        return true
    }

    /// Saved by an Atlas that counted from the Standard files but didn't
    /// write the split by page, nor which reader it was (until Jan 1, 2027):
    /// every launch took the file for an older one and read it all again.
    private var lostSplit: Bool {
        reader == nil && detailed == nil && processed.keys.contains { $0.contains(Self.detailedMark) }
    }

    /// The saved totals are everyone's where their Standard file is known;
    /// the other days stay marked. The split comes back with the files.
    private mutating func keepTotalsWithoutSplit() {
        processed = processed.filter { !$0.key.contains(Self.detailedMark) }
        let marked = Set(AppleReportKind.allCases.filter(\.namesPages).flatMap { kind in
            Set((facts[kind.rawValue] ?? []).map(\.day)).map { Self.key(kind, $0, isDetailed: false) }
        }).filter { processed[$0] == nil }
        detailedTotals = marked.isEmpty ? nil : marked
    }

    private static let detailedMark = "|detailed|"

    private static func key(_ kind: AppleReportKind, _ day: AnalyticsDay, isDetailed: Bool) -> String {
        isDetailed ? "\(kind.rawValue)\(detailedMark)\(day.number)" : "\(kind.rawValue)|\(day.number)"
    }

    /// The newest day of `kind`'s rows.
    func lastDay(_ kind: AppleReportKind) -> AnalyticsDay? {
        facts[kind.rawValue]?.last?.day
    }

    /// Where `kind` stands. `asked` is when Apple was asked for the app's
    /// reports (the request makes every report at once).
    func status(_ kind: AppleReportKind, asked: Date?, sellsSubscriptions: Bool, now: Date) -> ReportStatus {
        ReportStatus.make(
            kind, progress: progress(kind), asked: asked ?? firstChecked, firstChecked: firstChecked, lastChecked: lastChecked,
            sellsSubscriptions: sellsSubscriptions, now: now
        )
    }

    /// A check was made after the first reports were due, counting from
    /// Atlas's first check (never before the request): a report still
    /// without an instance then has had nothing to report.
    var isPastFirstReports: Bool {
        guard let firstChecked, let lastChecked else { return false }
        let due = firstChecked.addingTimeInterval(Double(ReportStatus.firstReportDays) * 86400)
        return AnalyticsDay(lastChecked) > AnalyticsDay(due)
    }

    /// Reports Apple may still be making: asked, and not due yet. A report
    /// still empty after that has had nothing to report, and isn't pending.
    func pending(asked: Date?, sellsSubscriptions: Bool, now: Date) -> [AppleReportKind] {
        AppleReportKind.allCases.filter { status($0, asked: asked, sellsSubscriptions: sellsSubscriptions, now: now).isWaiting }
    }

    /// Takes in a check: what Apple lists, then the instances, oldest
    /// processing first.
    mutating func apply(_ download: ReportsDownload, now: Date) {
        reader = Self.currentReader
        if firstChecked == nil { firstChecked = now }
        lastChecked = now
        for (kind, count) in download.listed {
            var entry = progress(kind)
            entry.isListed = true
            entry.instances = max(entry.instances, count)
            entry.weeklyOrMonthly = download.weeklyOrMonthly[kind]
            progress[kind.rawValue] = entry
        }
        for batch in download.batches.sorted(by: { $0.processing < $1.processing }) {
            apply(batch)
        }
        for kind in AppleReportKind.allCases {
            guard var list = facts[kind.rawValue], let last = list.last?.day else { continue }
            let cutoff = last.adding(-Self.keptDays)
            list.removeAll { $0.day < cutoff }
            facts[kind.rawValue] = list
            detailed?[kind.rawValue]?.removeAll { $0.day < cutoff }
            var entry = progress(kind)
            entry.lastDay = last
            progress[kind.rawValue] = entry
        }
    }

    private mutating func apply(_ batch: ReportBatch) {
        instanceIDs.insert(batch.instanceID)
        if !batch.isDetailed {
            var entry = progress(batch.kind)
            entry.isListed = true
            entry.rows += batch.facts.count
            progress[batch.kind.rawValue] = entry
        }
        let incoming = Dictionary(grouping: batch.facts, by: \.day)
        var replaced: Set<AnalyticsDay> = []
        for day in incoming.keys {
            let key = Self.key(batch.kind, day, isDetailed: batch.isDetailed)
            if let known = processed[key], known > batch.processing.number { continue }
            processed[key] = batch.processing.number
            replaced.insert(day)
        }
        guard !replaced.isEmpty else { return }
        let known = batch.isDetailed ? detailed?[batch.kind.rawValue] : facts[batch.kind.rawValue]
        let rows = ReportFact.merged((known ?? []).filter { !replaced.contains($0.day) } + replaced.flatMap { incoming[$0] ?? [] })
        guard !batch.isDetailed else {
            detailed = (detailed ?? [:]).merging([batch.kind.rawValue: rows]) { $1 }
            return
        }
        facts[batch.kind.rawValue] = rows
        detailedTotals?.subtract(replaced.map { Self.key(batch.kind, $0, isDetailed: false) })
        if detailedTotals?.isEmpty == true { detailedTotals = nil }
    }
}
