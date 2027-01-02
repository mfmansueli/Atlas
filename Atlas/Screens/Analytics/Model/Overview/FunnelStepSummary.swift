//
//  FunnelStepSummary.swift
//  Atlas
//

import Foundation

/// One step card of the Overview's funnel "From impression to paid" (board
/// 92): the count, one sentence in words ("5.4% of impressions opened the
/// page"), and the verdict against the previous period with its points
/// and, in the tooltip, how sure it is.
struct FunnelStepSummary: Hashable, Sendable, Identifiable {
    var stage: FunnelStage
    var count: String
    /// "5.4% of impressions opened the page", "+7% vs before", or why the
    /// step has no number; nil when the step before has none.
    var sentence: String?
    /// The sentence says why the number is missing (amber).
    var isGap = false
    var verdict: FunnelVerdict?
    /// "−0.4 pt" beside the verdict.
    var points: String?
    /// The words when there's no verdict: "Too few to tell", "No earlier
    /// period yet", "Fewer than 1 in 10".
    var plainWord: String?
    var howSure: HowSure?
    /// "Links brought 31 more, from 145 page views.": downloads the share of
    /// impressions leaves out.
    var links: String?

    var id: FunnelStage { stage }
    var title: String { stage.title }

    /// Every step of `report`. Downloads say their share of impressions,
    /// source by source against before: many downloads skip the page, so
    /// per page view would mislead.
    static func make(_ report: FunnelReport) -> [FunnelStepSummary] {
        report.steps.map { step in
            guard step.stage == .downloads, step.gap == nil, report.impressionRate != .missing else { return make(step, isNew: report.isNew) }
            var headline = step
            headline.rate = report.impressionRate
            headline.comparison = report.impressionComparison
            var summary = make(headline, isNew: report.isNew, base: .impressions)
            summary.links = links(report.totals)
            return summary
        }
    }

    private static func links(_ totals: FunnelTotals) -> String? {
        guard totals.linkDownloads > 0 else { return nil }
        let (downloads, views) = (AnalyticsText.count(totals.linkDownloads), AnalyticsText.count(totals.linkPageViews))
        return String(
            localized: "Links brought \(downloads) more, from \(views) page views.",
            comment: "kind:tooltip · Analytics funnel, downloads from links in apps and websites, which have no impressions"
        )
    }

    /// `base`: what the step's rate divides by, when it isn't the step
    /// before (downloads per impression).
    static func make(_ step: FunnelStep, isNew: Bool, base: FunnelStage? = nil) -> FunnelStepSummary {
        var summary = FunnelStepSummary(stage: step.stage, count: step.countText)
        if let gap = step.gap {
            summary.sentence = gap.text
            summary.isGap = true
            return summary
        }
        guard step.stage.previous != nil else { return first(step, summary: summary) }
        switch step.rate {
        case .missing:
            return summary
        case let .tooFew(count, total):
            summary.sentence = sentence(step.stage, count: count, total: total, base: base)
            if let bound = step.rate.upperBound {
                summary.plainWord = AnalyticsText.fewerThan(bound, startsSentence: true)
                summary.howSure = .notVerySure
            } else {
                summary.plainWord = ComparisonOutcome.tooFew.title
            }
            return summary
        case let .moreThanTotal(count, total):
            summary.sentence = more(step.stage, count: count, total: total, base: base)
            return summary
        case let .measured(rate):
            summary.sentence = sentence(step.stage, share: AnalyticsText.percent(rate.value), base: base)
        }
        guard let comparison = step.comparison else {
            if isNew { summary.plainWord = String(localized: "No earlier period yet", comment: "kind:label · a new app's funnel step") }
            return summary
        }
        summary.verdict = FunnelVerdict(comparison.outcome)
        summary.howSure = howSure(comparison.outcome)
        if summary.verdict == nil { summary.plainWord = comparison.outcome.title }
        if summary.verdict != nil, !comparison.pointsText.isEmpty { summary.points = comparison.pointsText }
        return summary
    }

    /// The first step's count against before: its change when real, both
    /// counts when it could be chance.
    private static func first(_ step: FunnelStep, summary: FunnelStepSummary) -> FunnelStepSummary {
        var summary = summary
        if let change = step.change {
            summary.sentence = String(localized: "\(change) vs before", comment: "kind:label · a count against the previous period")
        } else if let counts = step.countComparison {
            summary.sentence = AnalyticsText.against(AnalyticsText.count(counts.count), before: AnalyticsText.count(counts.previous))
        }
        guard let counts = step.countComparison else { return summary }
        // 3 against 1 isn't "about the same": it's too few to tell.
        if counts.outcome == .same, max(counts.count, counts.previous) < AnalyticsStatistics.minimumComparedCount {
            summary.plainWord = ComparisonOutcome.tooFew.title
        } else if let verdict = FunnelVerdict(counts.outcome) {
            summary.verdict = verdict
            summary.howSure = counts.howSure
        }
        return summary
    }

    /// "5.4% of impressions opened the page".
    static func sentence(_ stage: FunnelStage, share: String, base: FunnelStage? = nil) -> String? {
        if stage == .downloads, base == .impressions {
            return String(localized: "\(share) of impressions became downloads", comment: "kind:label · Analytics funnel step")
        }
        return switch stage {
        case .impressions: nil
        case .pageViews: String(localized: "\(share) of impressions opened the page", comment: "kind:label · Analytics funnel step")
        case .downloads: String(localized: "\(share) of page views downloaded", comment: "kind:label · Analytics funnel step")
        case .trials: String(localized: "\(share) of downloads started a trial", comment: "kind:label · Analytics funnel step")
        case .paid: String(localized: "\(share) of ended trials paid", comment: "kind:label · Analytics funnel step: trials that converted of trials that ended")
        }
    }

    /// Too few for a rate: the counts, "12 of 40 impressions opened the
    /// page".
    static func sentence(_ stage: FunnelStage, count: Int, total: Int, base: FunnelStage? = nil) -> String? {
        let (count, total) = (AnalyticsText.count(count), AnalyticsText.count(total))
        if stage == .downloads, base == .impressions {
            return String(localized: "\(count) of \(total) impressions became downloads", comment: "kind:label · funnel step, too few for a rate")
        }
        return switch stage {
        case .impressions: nil
        case .pageViews: String(localized: "\(count) of \(total) impressions opened the page", comment: "kind:label · funnel step, too few for a rate")
        case .downloads: String(localized: "\(count) of \(total) page views downloaded", comment: "kind:label · funnel step, too few for a rate")
        case .trials: String(localized: "\(count) of \(total) downloads started a trial", comment: "kind:label · funnel step, too few for a rate")
        case .paid: String(localized: "\(count) of \(total) ended trials paid", comment: "kind:label · funnel step, too few for a rate")
        }
    }

    /// More in the step than the one before: "3,400 downloads from the
    /// page, more than the 3,100 page views".
    static func more(_ stage: FunnelStage, count: Int, total: Int, base: FunnelStage? = nil) -> String? {
        let (count, total) = (AnalyticsText.count(count), AnalyticsText.count(total))
        if stage == .downloads, base == .impressions {
            return String(localized: "\(count) downloads, more than the \(total) impressions", comment: "kind:label · funnel step over 100%")
        }
        return switch stage {
        case .impressions: nil
        case .pageViews: String(localized: "\(count) page views, more than the \(total) impressions", comment: "kind:label · funnel step over 100%")
        case .downloads:
            String(localized: "\(count) downloads from the page, more than the \(total) page views", comment: "kind:label · funnel step over 100%")
        case .trials: String(localized: "\(count) trials, more than the \(total) downloads", comment: "kind:label · funnel step over 100%")
        case .paid: String(localized: "\(count) paid, more than the \(total) ended trials", comment: "kind:label · funnel step over 100%")
        }
    }

    /// The fixed words (README-DS §9): a difference that could be chance
    /// is Not very sure.
    static func howSure(_ outcome: ComparisonOutcome) -> HowSure? {
        outcome.howSure
    }

    /// The tooltip: what the count means, then how sure.
    var tooltip: String {
        let hint = [stage.hint, links].compactMap(\.self).joined(separator: "\n")
        guard let howSure else { return hint }
        return hint + "\n" + String(localized: "How sure: \(howSure.word)", comment: "kind:tooltip · Analytics funnel step")
    }

    /// "Product page views: 9,870. 5.4% of impressions opened the page.
    /// Worse, −0.4 pt, Sure."
    var accessibilityText: String {
        var parts = ["\(title): \(count)"]
        if let sentence { parts.append(sentence) }
        if let verdict {
            parts.append([verdict.title, points, howSure?.word].compactMap(\.self).joined(separator: ", "))
        } else if let plainWord {
            parts.append([plainWord, howSure?.word].compactMap(\.self).joined(separator: ", "))
        }
        if let links { parts.append(links) }
        return parts.joined(separator: ". ")
    }
}
