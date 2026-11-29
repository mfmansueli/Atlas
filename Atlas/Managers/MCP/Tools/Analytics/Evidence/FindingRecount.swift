//
//  FindingRecount.swift
//  Atlas
//

import Foundation

/// One piece of a finding's evidence counted again from what Atlas has:
/// what Atlas counts for the same slice and days, whether that matches
/// what the assistant gave, and how sure the stored counts make it.
struct FindingRecount: Hashable, Sendable {
    /// Counts this close match: a day still arriving (or Apple's ±2 noise
    /// in the Detailed reports) moves them a little between two reads.
    static func tolerance(_ stored: Int) -> Int {
        max(2, Int((Double(stored) * 0.05).rounded(.up)))
    }

    var evidence: FindingEvidence
    var period: AnalyticsPeriod?
    var storedCount: Int?
    var storedTotal: Int?
    /// Why the evidence can't stand, for the assistant; empty when it
    /// matches.
    var problems: [String] = []

    /// Counts `evidence` again in `dataset`.
    static func make(_ evidence: FindingEvidence, in dataset: AnalyticsDataset) -> FindingRecount {
        var recount = FindingRecount(evidence: evidence, period: evidence.period(in: dataset))
        if let problem = sliceProblem(evidence) {
            recount.problems.append(problem)
            return recount
        }
        guard let period = recount.period else {
            recount.problems.append("Atlas has no days of data to check \(evidence.metric.rawValue) against.")
            return recount
        }
        let totals = totals(evidence, period: period, in: dataset)
        recount.storedCount = evidence.metric.count(in: totals)
        recount.storedTotal = evidence.metric.isRate ? evidence.metric.total(in: totals) : nil
        recount.problems += recount.mismatches()
        return recount
    }

    /// The filters Apple's reports can't answer together.
    private static func sliceProblem(_ evidence: FindingEvidence) -> String? {
        if let territory = evidence.territory, TerritoryCatalog.standard.territory(alpha2: territory) == nil {
            return "“\(territory)” isn't an App Store territory's alpha-2 code."
        }
        if evidence.page != nil, evidence.territory != nil || evidence.device != nil {
            return "Apple's by-page report has no territories or devices: give page with source only, or territory without page."
        }
        if evidence.metric.needsSales, evidence.source != nil || evidence.page != nil {
            return "Apple doesn't link \(evidence.metric.countNoun) to a source or a product page: give territory or device only."
        }
        return nil
    }

    private static func totals(_ evidence: FindingEvidence, period: AnalyticsPeriod, in dataset: AnalyticsDataset) -> FunnelTotals {
        guard let page = evidence.page else { return dataset.totals(in: period, filter: evidence.filter) }
        let facts = dataset.pages.filter { fact in
            period.contains(fact.day) && fact.page.caseInsensitiveCompare(page) == .orderedSame
                && (evidence.source.map { $0 == fact.source } ?? true)
        }
        return FunnelTotals(
            impressions: facts.reduce(0) { $0 + $1.impressions },
            pageViews: facts.reduce(0) { $0 + $1.pageViews },
            downloads: facts.reduce(0) { $0 + $1.downloads }
        )
    }

    /// Where the assistant's counts and the stored ones part.
    private func mismatches() -> [String] {
        let metric = evidence.metric
        guard let storedCount, !metric.isRate || storedTotal != nil else {
            return ["Atlas has no \(metric.countNoun) for \(evidence.scope) to check against; get_analytics_funnel's notes say what's missing."]
        }
        let countOff = abs(storedCount - evidence.count) > Self.tolerance(storedCount)
        var totalOff = false
        if let given = evidence.total, let stored = storedTotal { totalOff = abs(stored - given) > Self.tolerance(stored) }
        guard countOff || totalOff else { return [] }
        let given = evidence.total.map { "\(evidence.count) of \($0)" } ?? "\(evidence.count)"
        let stored = storedTotal.map { "\(storedCount) \(metric.countNoun) of \($0) \(metric.totalNoun ?? "")" } ?? "\(storedCount) \(metric.countNoun)"
        let days = period.map { "\($0.first.iso) to \($0.last.iso)" } ?? ""
        return [
            "\(metric.rawValue) for \(evidence.scope), \(days): Atlas counts \(stored), you gave \(given). Read the same slice again "
                + "(get_analytics_breakdown with the same by, days and filter); a count from another source or period doesn't belong here.",
        ]
    }

    /// The rate the stored counts give; nil for a plain count.
    var rate: AnalyticsRate? {
        guard evidence.metric.isRate else { return nil }
        return AnalyticsStatistics.rate(count: storedCount, total: storedTotal)
    }

    /// The confidence meter's bars the stored counts earn, 1…3; nil for a
    /// plain count. Too few to tell is one.
    var bars: Int? {
        switch rate {
        case nil: nil
        case let .measured(measured): measured.bars
        case .tooFew, .moreThanTotal, .missing: 1
        }
    }

    /// "4 of 200 (App Store Search in BR, Nov 1–28)", for How sure.
    var summary: String {
        let counts = storedTotal.map { "\(AnalyticsText.count(storedCount ?? 0)) of \(AnalyticsText.count($0))" }
            ?? AnalyticsText.count(storedCount ?? 0)
        let days = period?.text ?? ""
        return String(
            localized: "\(counts) \(evidence.metric.countNoun) (\(evidence.scope), \(days))",
            comment: "kind:other · a finding's how sure, from its checked evidence"
        )
    }
}
