//
//  AnalyticsMCPJSON+LeftOut.swift
//  Atlas
//

import Foundation

/// Boards 95–96 over MCP: which territories the person left out of
/// Atlas's totals as their own or test traffic, and the two paths to a
/// download.
extension AnalyticsMCPJSON {
    /// `[{"territory": "IT", "name": "Italy"}]`; empty when nothing is
    /// left out.
    static func leftOut(_ dataset: AnalyticsDataset) -> JSONValue {
        .array(dataset.leftOut.map { code in
            ["territory": .string(code), "name": .string(AnalyticsDataset.territoryName(code))]
        })
    }

    /// The note every analytics tool adds while something is left out.
    static func leftOutNote(_ dataset: AnalyticsDataset) -> String? {
        guard dataset.hasLeftOut else { return nil }
        let names = dataset.leftOut.map { "\(AnalyticsDataset.territoryName($0)) (\($0))" }.joined(separator: ", ")
        return """
        The person left \(names) out of Atlas's totals as their own or test traffic: every number here, the findings and \
        After Changes count without it. Apple's reports and App Store Connect still count it. Respect it: don't plan work \
        for a left-out territory from these numbers, and don't quote totals with it in.
        """
    }

    /// Downloads straight from the results against downloads through the
    /// page, and each source's downloads per impression.
    static func twoPaths(_ report: TwoPathReport?) -> JSONValue {
        guard let report else { return .null }
        let sources: [JSONValue] = report.rows.compactMap { row in
            guard let source = row.source else { return nil }
            var object: [String: JSONValue] = [
                "source": .string(source.key),
                "impressions": row.hasImpressions ? .int(row.impressions) : .null,
                "pageViews": .int(row.pageViews),
                "downloads": .int(row.downloads),
                "straightFromResults": .int(row.straight),
            ]
            object["downloadsPerImpression"] = row.hasImpressions
                ? rate(AnalyticsStatistics.rate(count: row.downloads, total: row.impressions))
                : ["status": "noImpressions"]
            return .object(object)
        }
        return [
            "impressions": .int(report.impressions),
            "pageViews": .int(report.pageViews),
            "downloads": .int(report.downloads),
            "straightFromResults": .int(report.straight),
            "fromThePage": .int(report.fromPage),
            "headline": .string(report.title),
            "bySource": .array(sources),
            "complete": .bool(report.isComplete),
        ]
    }
}
