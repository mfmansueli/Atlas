//
//  EngagementArchive.swift
//  Atlas
//

import Foundation

/// One app's store-page facts as kept on this Mac, and which of Apple's
/// files they came from. Apple reprocesses days: a later file replaces an
/// earlier one's numbers for the same day, never adds to them.
struct EngagementArchive: Hashable, Sendable, Codable {
    /// Days kept: enough for 90 days against the 90 before.
    static let keptDays = 200
    /// How much of each file Atlas reads: 2 added Get taps, media views,
    /// unique counts and downloads without a page.
    static let currentReader = 2

    /// By territory, source and device (the Standard reports).
    var facts: [EngagementFact] = []
    /// By product page, source, referrer and campaign (the Detailed
    /// reports).
    var pageFacts: [EngagementFact] = []
    /// "kind|detailed|day" → the processing day its numbers came from.
    var processed: [String: Int] = [:]
    /// Instances already read, so they aren't downloaded again.
    var instanceIDs: Set<String> = []
    /// The reader that read `instanceIDs`; nil in archives saved before it
    /// was kept (reader 1).
    var reader: Int? = Self.currentReader
    /// "kind|day" of the Standard days an older reader read and the current
    /// one hasn't yet, so their taps say "not read" rather than zero.
    var olderReaderKeys: Set<String>?

    var isEmpty: Bool { facts.isEmpty && pageFacts.isEmpty }

    /// The newest day with any impressions or page views.
    var lastDay: AnalyticsDay? { facts.map(\.day).max() }
    var firstDay: AnalyticsDay? { facts.map(\.day).min() }

    /// The Standard days with facts whose taps, media views and downloads
    /// without a page weren't read: an older Atlas read them.
    var daysWithoutInputs: Set<AnalyticsDay> {
        Set((olderReaderKeys ?? []).compactMap { key in key.split(separator: "|").last.flatMap { Int($0) }.map(AnalyticsDay.init(number:)) })
    }

    /// After an update that reads more of each file: forgets which
    /// instances were read, so the next refresh reads them again. A file
    /// read again replaces its days' numbers, never adds to them, and the
    /// facts stay until then. Returns whether it forgot.
    mutating func rereadForNewerReader() -> Bool {
        guard (reader ?? 1) < Self.currentReader else { return false }
        reader = Self.currentReader
        instanceIDs = []
        let days = Set(facts.map(\.day))
        olderReaderKeys = Set(days.flatMap { day in EngagementReportKind.allCases.map { Self.inputKey($0, day) } })
        return true
    }

    /// Takes in downloaded instances, oldest processing first.
    mutating func apply(_ batches: [EngagementBatch]) {
        for batch in batches.sorted(by: { $0.processing < $1.processing }) {
            apply(batch)
        }
        guard let last = lastDay else { return }
        let cutoff = last.adding(-Self.keptDays)
        facts.removeAll { $0.day < cutoff }
        pageFacts.removeAll { $0.day < cutoff }
        olderReaderKeys = olderReaderKeys?.filter { key in
            key.split(separator: "|").last.flatMap { Int($0) }.map { $0 >= cutoff.number } ?? false
        }
    }

    private static func inputKey(_ kind: EngagementReportKind, _ day: AnalyticsDay) -> String {
        "\(kind.rawValue)|\(day.number)"
    }

    private mutating func apply(_ batch: EngagementBatch) {
        instanceIDs.insert(batch.instanceID)
        let incoming = Dictionary(grouping: batch.facts, by: \.day)
        var replaced: Set<AnalyticsDay> = []
        for day in incoming.keys {
            let key = "\(batch.kind.rawValue)|\(batch.isDetailed)|\(day.number)"
            if let known = processed[key], known > batch.processing.number { continue }
            processed[key] = batch.processing.number
            replaced.insert(day)
        }
        guard !replaced.isEmpty else { return }
        let fresh = replaced.flatMap { incoming[$0] ?? [] }
        if batch.isDetailed {
            // The page, and where people came from; the Standard report
            // has territories and devices.
            let byPage = fresh.map { fact in
                var fact = fact
                fact.territory = ""
                fact.device = ""
                return fact
            }
            pageFacts = Self.replacing(batch.kind, on: replaced, in: pageFacts, with: byPage)
        } else {
            facts = Self.replacing(batch.kind, on: replaced, in: facts, with: fresh)
            olderReaderKeys?.subtract(replaced.map { Self.inputKey(batch.kind, $0) })
        }
    }

    /// `existing` with `kind`'s counts on `days` cleared, then `fresh` added.
    private static func replacing(
        _ kind: EngagementReportKind, on days: Set<AnalyticsDay>, in existing: [EngagementFact], with fresh: [EngagementFact]
    ) -> [EngagementFact] {
        let cleared = existing.map { fact in
            guard days.contains(fact.day) else { return fact }
            var fact = fact
            switch kind {
            case .engagement:
                fact.impressions = 0
                fact.pageViews = 0
                fact.getTapsFromResults = 0
                fact.getTapsOnPage = 0
                fact.mediaViews = 0
                fact.uniqueImpressions = 0
                fact.uniquePageViews = 0
            case .downloads:
                fact.downloads = 0
                fact.redownloads = 0
                fact.downloadsWithoutPage = 0
            }
            return fact
        }
        return EngagementFact.merged(cleared + fresh).filter(\.hasCounts)
    }
}
