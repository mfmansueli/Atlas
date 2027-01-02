//
//  FindingRules+Zeros.swift
//  Atlas
//

import Foundation

/// Steps nobody passes: none of 800 downloads started a trial. Said only
/// when so many people came that it's hardly chance.
extension FindingRules {
    static let zeroPrefix = "zero."
    static let stabilityPrefix = "stability."

    /// What "nobody" is tested against: a zero is said when it's at least
    /// fairly sure that fewer than this share pass. Not an average of other
    /// apps. Impressions are times shown, often to the same people, so they
    /// need the most; trials that ended are decided one by one.
    static func zeroShare(_ stage: FunnelStage) -> Double? {
        switch stage {
        case .impressions: nil
        case .pageViews: 0.01
        case .downloads, .trials: 0.02
        case .paid: 0.1
        }
    }

    /// How sure nothing out of `total` is fewer than `share`; nil when it
    /// could be chance.
    static func zeroSureness(of total: Int, share: Double) -> HowSure? {
        let probability = AnalyticsStatistics.binomialTwoSided(0, of: total, share: share)
        return AnalyticsStatistics.confidence(score: AnalyticsStatistics.zScore(twoSidedP: probability, sign: -1))?.howSure
    }

    /// The steps nobody passed, leaving out the ones `besides` already says
    /// fell. Trials and subscriptions only over days whose sales were read.
    static func zeros(_ dataset: AnalyticsDataset, besides fallen: Set<AnalyticsFinding.ID> = [], now: Date) -> [AnalyticsFinding] {
        guard let period = dataset.findingPeriod else { return [] }
        let totals = dataset.totals(in: period)
        let sales = dataset.startsFindingPeriod.map { ($0, $0 == period ? totals : dataset.totals(in: $0)) }
        return FunnelStage.allCases.compactMap { stage in
            guard !fallen.contains("step.\(stage.rawValue)"), let (period, totals) = stage.isSales ? sales : (period, totals) else { return nil }
            return zero(stage, totals: totals, days: period.length, now: now)
        }
    }

    private static func zero(_ stage: FunnelStage, totals: FunnelTotals, days: Int, now: Date) -> AnalyticsFinding? {
        // An app can sell without a trial: any start counts.
        let count = stage == .trials ? totals.starts : totals.rateCount(stage)
        guard count == 0, let total = totals.rateTotal(stage), let share = zeroShare(stage), let sureness = zeroSureness(of: total, share: share)
        else { return nil }
        let people = AnalyticsText.count(total)
        let bound = AnalyticsStatistics.upperBound(count: 0, total: total)
        let few = AnalyticsText.fewerThan(bound)
        return AnalyticsFinding(
            id: zeroPrefix + stage.rawValue, source: .builtIn,
            title: zeroTitle(stage, people: people), why: zeroWhy(stage, few: few),
            numbers: [
                FindingNumber(label: stage.rateTitle, value: String(localized: "\(AnalyticsText.count(0)) of \(people)")),
                FindingNumber(label: String(localized: "Days counted", comment: "kind:label · a finding's number"), value: AnalyticsText.count(days)),
            ],
            sureness: sureness,
            surenessDetail: String(
                localized: "None of \(people) in \(days) days: 90% likely \(few).", comment: "kind:tooltip · how sure nobody passes a step of the funnel"
            ),
            action: action(for: stage), date: now, signal: bound
        )
    }

    private static func zeroTitle(_ stage: FunnelStage, people: String) -> String {
        switch stage {
        case .impressions, .pageViews:
            String(localized: "No page views from \(people) impressions", comment: "kind:suggestion-title · a step nobody passes")
        case .downloads:
            String(localized: "No downloads from \(people) page views", comment: "kind:suggestion-title · a step nobody passes")
        case .trials:
            String(localized: "No trials or subscriptions from \(people) downloads", comment: "kind:suggestion-title · a step nobody passes")
        case .paid:
            String(localized: "None of \(people) ended trials became paid", comment: "kind:suggestion-title · a step nobody passes")
        }
    }

    private static func zeroWhy(_ stage: FunnelStage, few: String) -> String {
        switch stage {
        case .impressions, .pageViews:
            String(localized: "Likely \(few) open it. Search and browse show the icon, name, subtitle and screenshots.", comment: "kind:why · a step nobody passes")
        case .downloads:
            String(localized: "Likely \(few) download from there. Check its first lines, screenshots and ratings.", comment: "kind:why · a step nobody passes")
        case .trials:
            String(localized: "Likely \(few) start one. Check that onboarding reaches the paywall and its products load.", comment: "kind:why · a step nobody passes")
        case .paid:
            String(localized: "Likely \(few) pay. At the end of a trial the price decides: check it in each country.", comment: "kind:why · a step nobody passes")
        }
    }
}
