//
//  AnalyticsDataset+LeftOut.swift
//  Atlas
//

import Foundation

/// Leaving a territory out (board 96): its facts leave every list the
/// totals are made from, so the funnel, Break It Down, findings, After
/// Changes and the analytics tools all count without it. Only Atlas's
/// copy changes; nothing is sent to Apple.
extension AnalyticsDataset {
    /// The dataset without `territories` (ISO alpha-2). Store-page facts of
    /// those territories move to `leftOutEngagement`; sales facts and the
    /// newer reports' rows of them are dropped. The Detailed reports
    /// (product pages, referrers, campaigns) don't name a territory, so
    /// they stay as Apple sent them.
    func leavingOut(_ territories: Set<String>) -> AnalyticsDataset {
        let codes = Set(territories.map { $0.uppercased() }.filter { !$0.isEmpty })
        guard !codes.isEmpty else { return self }
        var dataset = self
        dataset.leftOut = codes.sorted()
        dataset.leftOutEngagement = engagement.filter { codes.contains($0.territory) }
        dataset.engagement = engagement.filter { !codes.contains($0.territory) }
        dataset.events = events.filter { !codes.contains($0.territory) }
        dataset.subscribers = subscribers.filter { !codes.contains($0.territory) }
        dataset.active = active.filter { !codes.contains($0.territory) }
        dataset.reports = reports.leavingOut(codes)
        dataset.periods = periods.leavingOut(codes)
        return dataset
    }

    var hasLeftOut: Bool { !leftOut.isEmpty }

    /// "Italy", "Italy and Spain": the left-out territories' names.
    var leftOutNames: String {
        leftOut.map(Self.territoryName).formatted(.list(type: .and))
    }

    static func territoryName(_ code: String) -> String {
        TerritoryCatalog.standard.territory(alpha2: code)?.name ?? code
    }
}

extension ReportsArchive {
    /// The newer reports without the rows of `territories`, in the reports
    /// that split by territory.
    func leavingOut(_ territories: Set<String>) -> ReportsArchive {
        var archive = self
        archive.facts = Self.rows(facts, without: territories)
        archive.detailed = detailed.map { Self.rows($0, without: territories) }
        return archive
    }

    static func rows(_ facts: [String: [ReportFact]], without territories: Set<String>) -> [String: [ReportFact]] {
        var kept = facts
        for (raw, rows) in facts {
            guard let kind = AppleReportKind(rawValue: raw), let index = kind.dimensions.firstIndex(of: .territory) else { continue }
            kept[raw] = rows.filter { row in
                !(row.values.indices.contains(index) && territories.contains(row.values[index].uppercased()))
            }
        }
        return kept
    }
}
