//
//  FindingEvidence.swift
//  Atlas
//

import Foundation

/// One number a finding rests on, as add_finding's `evidence` gives it:
/// the metric, the slice (territory, source, device or product page), the
/// days and the counts. Atlas counts the same slice again from what it has
/// and refuses the finding when the two disagree.
struct FindingEvidence: Hashable, Sendable {
    /// At most this many per finding.
    static let limit = 3

    var metric: FindingEvidenceMetric
    var count: Int
    /// What `count` is out of, for a rate.
    var total: Int?
    /// ISO alpha-2, e.g. "BR".
    var territory: String?
    /// Apple's source name, e.g. "App Store Search".
    var source: String?
    var device: String?
    /// A product page by the name Apple's reports give it.
    var page: String?
    /// 7, 28 or 90 days, ending on `through`.
    var days = 28
    /// The period's last day; nil for the newest day Atlas has.
    var through: AnalyticsDay?

    var filter: FactFilter {
        FactFilter(territories: territory.map { [$0] }, source: source, device: device)
    }

    /// The period it covers in `dataset`; nil without data.
    func period(in dataset: AnalyticsDataset) -> AnalyticsPeriod? {
        guard let last = through ?? dataset.through else { return nil }
        return AnalyticsPeriod(ending: last, length: days)
    }

    /// "App Store Search in BR", "the default product page", "everything".
    var scope: String {
        var parts: [String] = []
        if let page { parts.append("page “\(page)”") }
        if let source { parts.append(source) }
        if let device { parts.append(device) }
        if let territory { parts.append("in \(territory)") }
        return parts.isEmpty ? "all of the app" : parts.joined(separator: " ")
    }

    // MARK: - Reading

    /// The `evidence` argument: one object or a list of up to three.
    static func parse(_ arguments: MCPToolArguments) throws -> [FindingEvidence] {
        guard let value = arguments.values["evidence"], !value.isNull else { return [] }
        let items = value.arrayValue ?? [value]
        guard items.count <= limit else { throw MCPToolError.invalidArgument(name: "evidence", expected: "at most \(limit) objects") }
        return try items.enumerated().map { index, item in try parse(item, index: index) }
    }

    private static func parse(_ value: JSONValue, index: Int) throws -> FindingEvidence {
        let name = "evidence[\(index)]"
        guard value.objectValue != nil else { throw MCPToolError.invalidArgument(name: name, expected: "an object") }
        guard let metric = value["metric"]?.stringValue.flatMap(FindingEvidenceMetric.init(rawValue:)) else {
            throw MCPToolError.invalidArgument(name: "\(name).metric", expected: FindingEvidenceMetric.names)
        }
        guard let count = value["count"]?.intValue, count >= 0 else {
            throw MCPToolError.invalidArgument(name: "\(name).count", expected: "a whole number, 0 or more")
        }
        var evidence = FindingEvidence(metric: metric, count: count)
        evidence.total = value["total"]?.intValue
        if metric.isRate, evidence.total == nil {
            throw MCPToolError.invalidArgument(name: "\(name).total", expected: "the \(metric.totalNoun ?? "total") the rate is out of")
        }
        evidence.territory = value["territory"]?.stringValue.map { $0.uppercased() }
        evidence.source = value["source"]?.stringValue.map(sourceName)
        evidence.device = value["device"]?.stringValue
        evidence.page = value["page"]?.stringValue
        if let days = value["days"]?.intValue {
            guard [7, 28, 90].contains(days) else { throw MCPToolError.invalidArgument(name: "\(name).days", expected: "7, 28 or 90") }
            evidence.days = days
        }
        if let through = value["through"]?.stringValue {
            guard let day = AnalyticsDay(iso: through) else { throw MCPToolError.invalidArgument(name: "\(name).through", expected: "a date like 2026-11-09") }
            evidence.through = day
        }
        return evidence
    }

    /// Apple's spelling of a source, also from short names ("search").
    static func sourceName(_ value: String) -> String {
        switch value.lowercased().replacingOccurrences(of: " ", with: "") {
        case "search", "appstoresearch": "App Store Search"
        case "browse", "appstorebrowse": "App Store Browse"
        case "appreferrer": "App Referrer"
        case "webreferrer": "Web Referrer"
        default: EngagementReportParser.sourceName(value)
        }
    }
}
